#!/usr/bin/env bash
set -euo pipefail

# Safe ordered teardown for Production to avoid dangling ALB/ENI/SecurityGroup/S3 locks.
# Usage:
#   export ENV=prod
#   export AWS_REGION=ap-southeast-1
#   export STATE_BUCKET="retail-store-prod-tfstate-<ACCOUNT_ID>"
#   ./scripts/99-safe-destroy.sh

ENV="${ENV:-prod}"
AWS_REGION="${AWS_REGION:-us-east-1}"
STATE_BUCKET="${STATE_BUCKET:?Set STATE_BUCKET before running safe destroy}"
TFVARS="../envs/${ENV}.tfvars"

echo "=== Step 1: Disable ArgoCD selfHeal, Delete Ingress (ALB), Apps & Monitoring PVCs ==="
# Stop automated sync/selfHeal before deleting Ingress or child resources
for app in platform-bootstrap retail-store; do
  kubectl -n argocd patch application "$app" --type=json \
    -p='[{"op":"remove","path":"/spec/syncPolicy/automated"}]' >/dev/null 2>&1 || true
done

# Delete Ingress while AWS Load Balancer Controller is still running so ALB/ENIs deprovision cleanly
kubectl delete ingress -n retail-store --all --ignore-not-found=true || true
if ! kubectl wait --for=delete ingress --all -n retail-store --timeout=120s 2>/dev/null; then
  echo "[WARN] Ingress still finalizing after 120s; waiting an extra 30s for ALB cleanup..."
  sleep 30
fi

# Ensure cluster-autoscaler does not block deletion if an older cluster has an invalid finalizer
if kubectl -n argocd get application cluster-autoscaler -o jsonpath='{.metadata.finalizers}' 2>/dev/null | grep -q 'resources-finalizer\.argocd\.argocd\.io'; then
  kubectl -n argocd patch application cluster-autoscaler --type=merge \
    -p='{"metadata":{"finalizers":["resources-finalizer.argocd.argoproj.io"]}}' || true
fi

kubectl delete deployment ca-inflate -n default --ignore-not-found=true || true
kubectl delete application platform-bootstrap -n argocd --ignore-not-found=true --timeout=120s || true
kubectl delete pvc -n monitoring --all --ignore-not-found=true --timeout=60s || true
kubectl wait --for=delete pvc --all -n monitoring --timeout=120s 2>/dev/null || sleep 15

echo "=== Step 2: Empty & Delete Loki S3 Bucket ==="
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text 2>/dev/null || true)
LOKI_BUCKET=$(terraform -chdir="iac/04-eks" output -raw loki_s3_bucket_name 2>/dev/null || true)
[[ -z "$LOKI_BUCKET" && -n "$ACCOUNT_ID" ]] && LOKI_BUCKET="${PROJECT:-retail-store}-${ENV}-loki-logs-${ACCOUNT_ID}"
if [[ -n "$LOKI_BUCKET" ]] && aws s3api head-bucket --bucket "$LOKI_BUCKET" --region "$AWS_REGION" >/dev/null 2>&1; then
  echo "Emptying & deleting s3://${LOKI_BUCKET}..."
  aws s3 rb "s3://${LOKI_BUCKET}" --force --region "$AWS_REGION" || true
else
  echo "[INFO] Loki S3 bucket not present or already removed."
fi

export TF_VAR_state_bucket="${STATE_BUCKET}"
echo "=== Step 3: Destroy Terraform Layers in Reverse Order ==="
for layer in 05-platform-addons 04-eks 03-data 02-security-edge 01-network; do
  if [[ "$layer" == "03-data" ]]; then
    echo ">>> Removing RDS deletion protection (if enabled) before destroy..."
    for db in "${PROJECT:-retail-store}-${ENV}-catalog-mysql" "${PROJECT:-retail-store}-${ENV}-orders-pg"; do
      aws rds modify-db-instance --db-instance-identifier "$db" --no-deletion-protection --apply-immediately --region "$AWS_REGION" >/dev/null 2>&1 || true
    done
    for db in "${PROJECT:-retail-store}-${ENV}-catalog-mysql" "${PROJECT:-retail-store}-${ENV}-orders-pg"; do
      aws rds wait db-instance-available --db-instance-identifier "$db" --region "$AWS_REGION" >/dev/null 2>&1 || true
    done
  fi
  echo ">>> Destroying iac/${layer}..."
  terraform -chdir="iac/${layer}" init -reconfigure \
    -backend-config="bucket=${STATE_BUCKET}" \
    -backend-config="key=${ENV}/${layer}/terraform.tfstate" \
    -backend-config="region=${AWS_REGION}" \
    -input=false
  terraform -chdir="iac/${layer}" destroy \
    -var-file="$TFVARS" \
    -auto-approve
  if [[ "$layer" == "03-data" ]]; then
    for snap in "${PROJECT:-retail-store}-${ENV}-catalog-final" "${PROJECT:-retail-store}-${ENV}-orders-final"; do
      aws rds delete-db-snapshot --db-snapshot-identifier "$snap" --region "$AWS_REGION" >/dev/null 2>&1 || true
    done
    # Force-delete Secrets Manager secrets (recovery_window=7 in prod) so rapid re-deploys do not fail
    for sec in catalog/db orders/db checkout/valkey grafana/db; do
      aws secretsmanager delete-secret --secret-id "${PROJECT:-retail-store}-${ENV}/${sec}" --force-delete-without-recovery --region "$AWS_REGION" >/dev/null 2>&1 || true
    done
  fi
done

echo ""
echo "[DONE] Layers 01..05 destroyed. Layer 00-bootstrap (S3 state bucket) preserved."
