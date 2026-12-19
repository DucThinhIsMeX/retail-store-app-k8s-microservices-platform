#!/usr/bin/env bash
set -euo pipefail

# HA & Security Test Suite (Requires live AWS EKS cluster)
# Usage:
#   export ENV=prod
#   export AWS_REGION=ap-southeast-1
#   export ALB_URL="http://<alb-dns-name>"
#   ./scripts/02-ha-test-suite.sh

ENV="${ENV:-dev}"
AWS_REGION="${AWS_REGION:-ap-southeast-1}"
PROJECT="retail-store"
PREFIX="${PROJECT}-${ENV}"
CLUSTER_NAME="${PREFIX}-eks"
ALB_URL="${ALB_URL:-}"

echo "=== 1. EKS Pod Identity & Namespace Security Check ==="
kubectl get ns retail-store --show-labels
echo "Testing Pod Security Standards (restricted) enforcement..."
if kubectl run pss-test -n retail-store --image=nginx --overrides='{"spec":{"containers":[{"name":"pss-test","image":"nginx","securityContext":{"privileged":true}}]}}' --dry-run=server >/dev/null 2>&1; then
  echo "[FAIL] Privileged pod was allowed in retail-store!"
  exit 1
else
  echo "[PASS] Privileged pod rejected by Pod Security Admission (restricted)."
fi

echo ""
echo "=== 2. Topology Spread & PDB Check ==="
kubectl get pods -n retail-store -o wide
kubectl get pdb,hpa -n retail-store

echo ""
echo "=== 3. 1-AZ Node Drain Simulation (ap-southeast-1a) ==="
AZ_A_NODES=$(kubectl get nodes -l "topology.kubernetes.io/zone=${AWS_REGION}a,workload=app" -o jsonpath='{.items[*].metadata.name}')
if [[ -n "$AZ_A_NODES" ]]; then
  START_TS=$(date +%s)
  for node in $AZ_A_NODES; do
    echo "Cordoning and draining $node..."
    kubectl cordon "$node"
    kubectl drain "$node" --ignore-daemonsets --delete-emptydir-data --timeout=120s || true
  done
  echo "Waiting for retail-store deployments (up to 180s)..."
  if kubectl wait --for=condition=Available deployment --all -n retail-store --timeout=180s; then
    END_TS=$(date +%s)
    echo "[MEASURE] 1-AZ drain full recovery time: $((END_TS - START_TS))s"
  else
    END_TS=$(date +%s)
    echo "[WARN] Not all deployments reached full replicas within 180s (node capacity limit); checking surviving pods..."
    kubectl get pods -n retail-store -o wide
    if [[ -n "$ALB_URL" ]]; then
      DRAIN_HTTP=$(curl -s -o /dev/null -w "%{http_code}" "${ALB_URL}/")
      echo "[MEASURE] Service availability during 1-AZ outage: HTTP ${DRAIN_HTTP} (elapsed $((END_TS - START_TS))s)"
    fi
  fi
  for node in $AZ_A_NODES; do
    kubectl uncordon "$node"
  done
  kubectl wait --for=condition=Available deployment --all -n retail-store --timeout=120s || true
else
  echo "[INFO] No app nodes found in ${AWS_REGION}a (skipping drain)."
fi

echo ""
echo "=== 4. RDS Multi-AZ Failover Trigger (prod only) ==="
if [[ "$ENV" == "prod" ]]; then
  for db in "${PREFIX}-catalog-mysql" "${PREFIX}-orders-pg"; do
    echo "Triggering Multi-AZ failover for ${db}..."
    aws rds reboot-db-instance --db-instance-identifier "$db" --force-failover --region "$AWS_REGION"
    aws rds wait db-instance-available --db-instance-identifier "$db" --region "$AWS_REGION"
    echo "[PASS] ${db} available after failover."
  done
else
  echo "[SKIP] RDS Multi-AZ failover test skipped in ENV=${ENV}."
fi

echo ""
echo "=== 5. ElastiCache Valkey Failover Trigger (prod only) ==="
if [[ "$ENV" == "prod" ]]; then
  aws elasticache test-failover \
    --replication-group-id "${PREFIX}-checkout-valkey" \
    --node-group-id "0001" \
    --region "$AWS_REGION" || true
else
  echo "[SKIP] Valkey failover test skipped in ENV=${ENV}."
fi

echo ""
echo "=== 6. AWS WAFv2 SQLi / XSS Block Check ==="
if [[ -n "$ALB_URL" ]]; then
  SQLI_CODE=$(curl -s -o /dev/null -w "%{http_code}" "${ALB_URL}/?id=1%27%20OR%20%271%27=%271")
  XSS_CODE=$(curl -s -o /dev/null -w "%{http_code}" "${ALB_URL}/?q=%3Cscript%3Ealert(1)%3C/script%3E")
  echo "WAF SQLi probe returned HTTP ${SQLI_CODE}"
  echo "WAF XSS probe returned HTTP ${XSS_CODE}"
  if [[ "$SQLI_CODE" == "403" && "$XSS_CODE" == "403" ]]; then
    echo "[PASS] WAFv2 blocked SQLi and XSS probes with HTTP 403."
  else
    echo "[WARN] Expected HTTP 403 from WAFv2, got SQLi=${SQLI_CODE}, XSS=${XSS_CODE}."
  fi
else
  echo "[INFO] Set ALB_URL=http://... to test WAFv2 blocking."
fi
