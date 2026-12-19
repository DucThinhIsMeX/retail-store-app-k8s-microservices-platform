#!/usr/bin/env bash
set -euo pipefail

# Safe ordered teardown to avoid dangling ALB/ENI/SecurityGroup locks.
# Usage:
#   export ENV=dev
#   export STATE_BUCKET="retail-store-dev-tfstate-<ACCOUNT_ID>"
#   ./scripts/99-safe-destroy.sh

ENV="${ENV:-dev}"
AWS_REGION="${AWS_REGION:-ap-southeast-1}"
STATE_BUCKET="${STATE_BUCKET:?Set STATE_BUCKET before running safe destroy}"
TFVARS="../envs/${ENV}.tfvars"

echo "=== Step 1: Delete Kubernetes Ingress & Karpenter NodePools ==="
kubectl delete ingress -n retail-store --all --ignore-not-found=true || true
echo "Waiting 30s for AWS Load Balancer Controller to deprovision ALB..."
sleep 30
kubectl delete nodepool --all --ignore-not-found=true || true
kubectl delete ec2nodeclass --all --ignore-not-found=true || true
sleep 20

echo "=== Step 2: Destroy Terraform Layers in Reverse Order ==="
for layer in 05-platform-addons 04-eks 03-data 02-security-edge 01-network; do
  echo ">>> Destroying iac/${layer}..."
  terraform -chdir="iac/${layer}" init \
    -backend-config="bucket=${STATE_BUCKET}" \
    -backend-config="key=${ENV}/${layer}/terraform.tfstate" \
    -backend-config="region=${AWS_REGION}" \
    -input=false
  terraform -chdir="iac/${layer}" destroy \
    -var-file="$TFVARS" \
    -var="state_bucket=${STATE_BUCKET}" \
    -auto-approve
done

echo ""
echo "[DONE] Layers 01..05 destroyed. Layer 00-bootstrap (S3 state bucket) preserved."
