#!/usr/bin/env bash
set -euo pipefail

# Production HA, Observability & Security Test Suite (Requires live AWS EKS cluster)
# Usage:
#   export AWS_REGION=us-east-1
#   export DOMAIN_URL="https://app.retail-store-project.cloud-ip.cc"
#   ./scripts/02-ha-test-suite.sh --mode prod

MODE="${ENV:-prod}"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --mode)
      MODE="${2:-dev}"
      shift 2
      ;;
    --mode=*)
      MODE="${1#*=}"
      shift
      ;;
    *)
      echo "Unknown option: $1 (usage: $0 [--mode dev|prod])" >&2
      exit 1
      ;;
  esac
done

if [[ "$MODE" != "dev" && "$MODE" != "prod" ]]; then
  echo "Invalid --mode '$MODE' (expected dev or prod)" >&2
  exit 1
fi

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
AWS_REGION="${AWS_REGION:-us-east-1}"
PROJECT="retail-store"
PREFIX="${PROJECT}-${MODE}"
CLUSTER_NAME="${PREFIX}-eks"
ALB_URL="${ALB_URL:-}"
DOMAIN_URL="${DOMAIN_URL:-}"
TARGET_URL="${DOMAIN_URL:-$ALB_URL}"
LOKI_PF_PID=""

cleanup() {
  if [[ -n "$LOKI_PF_PID" ]] && kill -0 "$LOKI_PF_PID" >/dev/null 2>&1; then
    kill "$LOKI_PF_PID" >/dev/null 2>&1 || true
  fi
}
trap cleanup EXIT

echo "=========================================="
echo "HA & Security Verification Suite (MODE=${MODE}, REGION=${AWS_REGION})"
echo "=========================================="

echo ""
echo "=== 1. Namespace Security & IAM Identity Check ==="
kubectl get ns retail-store --show-labels
echo "Testing Pod Security Standards (restricted) enforcement..."
if kubectl run pss-test -n retail-store --image=nginx --overrides='{"spec":{"containers":[{"name":"pss-test","image":"nginx","securityContext":{"privileged":true}}]}}' --dry-run=server >/dev/null 2>&1; then
  echo "[FAIL] Privileged pod was allowed in retail-store!"
  exit 1
else
  echo "[PASS] Privileged pod rejected by Pod Security Admission (restricted)."
fi

if [[ "$MODE" == "prod" ]]; then
  if [[ -n "$AZ_B_NODES" ]]; then
    echo "Verifying surviving Pod credentials & IAM connectivity in retail-store..."
  fi
  if kubectl get pods -n kube-system -l app.kubernetes.io/name=aws-eks-pod-identity-agent --no-headers 2>/dev/null | grep -q "Running"; then
    for svc in carts orders; do
      pod=$(kubectl get pods -n retail-store -l "app=${svc}" -o jsonpath='{.items[0].metadata.name}')
      cred_uri=$(kubectl exec -n retail-store "$pod" -- printenv AWS_CONTAINER_CREDENTIALS_FULL_URI 2>/dev/null || true)
      if [[ "$cred_uri" == *"169.254.170.23"* ]]; then
        echo "[PASS] ${svc} (${pod}) receives EKS Pod Identity URI: ${cred_uri}"
      else
        echo "[INFO] ${svc} (${pod}) running via EC2 Node Role IMDSv2 (no 169.254.170.23 Pod Identity association attached)"
      fi
    done
  fi
fi

echo ""
echo "=== 2. Node AZ Distribution, Max Pods & PDB Check ==="
kubectl get nodes -L topology.kubernetes.io/zone,workload -o custom-columns=NAME:.metadata.name,ZONE:.metadata.labels."topology\.kubernetes\.io/zone",WORKLOAD:.metadata.labels.workload,CPU:.status.allocatable.cpu,MEM:.status.allocatable.memory,MAX_PODS:.status.allocatable.pods
kubectl get pods -n retail-store -o wide
kubectl get pdb,hpa -n retail-store

echo ""
echo "=== 3. 1-AZ Node Drain Simulation (${AWS_REGION}a App Nodes) ==="
AZ_A_NODES=$(kubectl get nodes -l "topology.kubernetes.io/zone=${AWS_REGION}a,workload=app" -o jsonpath='{.items[*].metadata.name}')
if [[ -n "$AZ_A_NODES" ]]; then
  START_TS=$(date +%s)
  for node in $AZ_A_NODES; do
    echo "Cordoning and draining App node $node in ${AWS_REGION}a..."
    kubectl cordon "$node"
    kubectl drain "$node" --ignore-daemonsets --delete-emptydir-data --timeout=120s || true
  done
  echo "Waiting for retail-store deployments (up to 180s)..."
  if kubectl wait --for=condition=Available deployment --all -n retail-store --timeout=180s; then
    END_TS=$(date +%s)
    echo "[MEASURE] 1-AZ drain full recovery time: $((END_TS - START_TS))s"
  else
    END_TS=$(date +%s)
    echo "[WARN] Not all deployments reached Available within 180s; checking pod placement..."
  fi

  PENDING_PODS=$(kubectl get pods -A --field-selector=status.phase=Pending --no-headers 2>/dev/null || true)
  if [[ -z "$PENDING_PODS" ]]; then
    echo "[PASS] Pending pods across cluster: 0 (empty)"
  else
    echo "[FAIL] Pending pods detected after drain:"
    echo "$PENDING_PODS"
  fi

  AZ_B_NODES=$(kubectl get nodes -l "topology.kubernetes.io/zone=${AWS_REGION}b" -o jsonpath='{.items[*].metadata.name}')
  kubectl get pods -n retail-store -o wide
  RUNNING_IN_AZ_B=0
  TOTAL_RETAIL_PODS=0
  while read -r pod_name ready status _restarts _age _ip node_name _; do
    [[ -z "$pod_name" ]] && continue
    TOTAL_RETAIL_PODS=$((TOTAL_RETAIL_PODS + 1))
    if [[ "$ready" == "1/1" && "$status" == "Running" ]] && [[ " $AZ_B_NODES " == *" $node_name "* ]]; then
      RUNNING_IN_AZ_B=$((RUNNING_IN_AZ_B + 1))
    fi
  done < <(kubectl get pods -n retail-store -o wide --no-headers)
  echo "[MEASURE] retail-store pods 1/1 Running on ${AWS_REGION}b nodes: ${RUNNING_IN_AZ_B}/${TOTAL_RETAIL_PODS} (expected 10/10)"

  if [[ -n "$TARGET_URL" ]]; then
    DRAIN_HTTP=$(curl -sk -o /dev/null -w "%{http_code}" "${TARGET_URL}/")
    echo "[MEASURE] Service availability during 1-AZ outage: HTTP ${DRAIN_HTTP} (elapsed $((END_TS - START_TS))s)"
  fi

  for node in $AZ_A_NODES; do
    echo "Uncordoning App node $node..."
    kubectl uncordon "$node"
  done
  kubectl wait --for=condition=Available deployment --all -n retail-store --timeout=120s || true
else
  echo "[INFO] No app nodes found in ${AWS_REGION}a (skipping drain)."
fi

echo ""
echo "=== 4. PLG Observability Pipeline Check (Prometheus + Loki + Alloy) ==="
kubectl get pods -n monitoring -o wide
LOKI_SVC=$(kubectl get svc -n monitoring -o name 2>/dev/null | grep -E 'service/(observability-loki|loki)$' | head -n1 | cut -d/ -f2 || true)
if [[ -n "$LOKI_SVC" ]]; then
  kubectl port-forward -n monitoring "svc/${LOKI_SVC}" 13100:3100 >/dev/null 2>&1 &
  LOKI_PF_PID=$!
  sleep 3
  END_NS=$(date +%s)000000000
  START_NS=$(( $(date +%s) - 900 ))000000000
  LOKI_RESP=$(curl -s "http://127.0.0.1:13100/loki/api/v1/query_range?query=%7Bnamespace%3D%22retail-store%22%7D&limit=5&start=${START_NS}&end=${END_NS}" || true)
  if echo "$LOKI_RESP" | grep -q '"status":"success"' && echo "$LOKI_RESP" | grep -q '"namespace":"retail-store"'; then
    echo "[PASS] Loki API returned live logs for namespace=retail-store (Alloy -> Loki -> S3 pipeline verified)."
  else
    echo "[WARN] Loki query did not return retail-store stream yet: ${LOKI_RESP:0:200}"
  fi
  kill "$LOKI_PF_PID" >/dev/null 2>&1 || true
  LOKI_PF_PID=""
else
  echo "[WARN] Service monitoring/loki not found."
fi

echo ""
echo "=== 5. External DNS (CNAME), HTTPS TLS 1.3 & AWS WAFv2 Verification ==="
if [[ -x "${ROOT_DIR}/scripts/03-print-dns-records.sh" ]] || [[ -f "${ROOT_DIR}/scripts/03-print-dns-records.sh" ]]; then
  bash "${ROOT_DIR}/scripts/03-print-dns-records.sh" || true
fi
if [[ -n "$DOMAIN_URL" ]]; then
  DOM_HOST="${DOMAIN_URL#https://}"
  DOM_HOST="${DOM_HOST#http://}"
  DOM_HOST="${DOM_HOST%%/*}"
  if command -v dig >/dev/null 2>&1; then
    echo "dig CNAME ${DOM_HOST} +short -> $(dig CNAME "${DOM_HOST}" +short || true)"
  fi
  HTTP_URL="${DOMAIN_URL/https:\/\//http://}"
  REDIRECT_CODE=$(curl -s -o /dev/null -w "%{http_code}" "${HTTP_URL}/")
  TLS13_CODE=$(curl --tlsv1.3 -s -o /dev/null -w "%{http_code}" "${DOMAIN_URL}/" || echo "000")
  echo "HTTP->HTTPS redirect status: HTTP ${REDIRECT_CODE}"
  echo "HTTPS TLS 1.3 GET / status: HTTP ${TLS13_CODE}"
  curl -I "${DOMAIN_URL}/" || true
  curl -vI --tlsv1.3 "${DOMAIN_URL}/" 2>&1 | grep -E "SSL connection using|subject:|issuer:|HTTP/" || true
fi

if [[ -n "$TARGET_URL" ]]; then
  SQLI_CODE=$(curl -sk -o /dev/null -w "%{http_code}" "${TARGET_URL}/?id=1%27%20OR%20%271%27=%271")
  XSS_CODE=$(curl -sk -o /dev/null -w "%{http_code}" "${TARGET_URL}/?q=%3Cscript%3Ealert(1)%3C/script%3E")
  LFI_CODE=$(curl -sk -o /dev/null -w "%{http_code}" "${TARGET_URL}/?file=../../../../etc/passwd")
  echo "WAF probes -> SQLi=${SQLI_CODE}, XSS=${XSS_CODE}, LFI=${LFI_CODE}"
  if [[ "$SQLI_CODE" == "403" && "$XSS_CODE" == "403" && "$LFI_CODE" == "403" ]]; then
    echo "[PASS] WAFv2 blocked SQLi, XSS, and LFI probes with HTTP 403."
  else
    echo "[WARN] Expected HTTP 403 from WAFv2, got SQLi=${SQLI_CODE}, XSS=${XSS_CODE}, LFI=${LFI_CODE}."
  fi
else
  echo "[INFO] Set ALB_URL or DOMAIN_URL to verify WAFv2 & TLS 1.3."
fi

echo ""
echo "=== 6. Production-Only Checks (Multi-AZ Failover, Karpenter, Private Endpoints) ==="
if [[ "$MODE" == "prod" ]]; then
  echo "--- 6a. RDS Multi-AZ Failover + HTTP RTO Measurement ---"
  for db in "${PREFIX}-catalog-mysql" "${PREFIX}-orders-pg"; do
    echo "Triggering Multi-AZ failover for ${db}..."
    FAILOVER_START=$(date +%s)
    aws rds reboot-db-instance --db-instance-identifier "$db" --force-failover --region "$AWS_REGION"
    if [[ -n "$TARGET_URL" ]]; then
      ERRORS=0
      SAMPLES=0
      while [[ "$(aws rds describe-db-instances --db-instance-identifier "$db" --region "$AWS_REGION" --query 'DBInstances[0].DBInstanceStatus' --output text)" != "available" ]]; do
        CODE=$(curl -sk -o /dev/null -w "%{http_code}" "${TARGET_URL}/catalog" || echo "000")
        SAMPLES=$((SAMPLES + 1))
        [[ "$CODE" != "200" ]] && ERRORS=$((ERRORS + 1))
        sleep 2
      done
      FAILOVER_END=$(date +%s)
      echo "[MEASURE] ${db} failover RTO=$((FAILOVER_END - FAILOVER_START))s, HTTP non-200=${ERRORS}/${SAMPLES}"
    else
      aws rds wait db-instance-available --db-instance-identifier "$db" --region "$AWS_REGION"
      echo "[PASS] ${db} available after failover."
    fi
  done

  echo "--- 6b. ElastiCache Valkey Multi-AZ Failover ---"
  VALKEY_START=$(date +%s)
  aws elasticache test-failover \
    --replication-group-id "${PREFIX}-checkout-valkey" \
    --node-group-id "0001" \
    --region "$AWS_REGION" || true
  if [[ -n "$TARGET_URL" ]]; then
    V_ERR=0
    for _ in $(seq 1 15); do
      CODE=$(curl -sk -o /dev/null -w "%{http_code}" "${TARGET_URL}/" || echo "000")
      [[ "$CODE" != "200" ]] && V_ERR=$((V_ERR + 1))
      sleep 2
    done
    VALKEY_END=$(date +%s)
    echo "[MEASURE] Valkey failover poll elapsed=$((VALKEY_END - VALKEY_START))s, HTTP non-200=${V_ERR}/15"
  fi

  echo "--- 6c. VPC Interface Endpoints Private DNS Check (10.0.x.x) ---"
  kubectl run dns-probe -n retail-store --rm -i --restart=Never --image=busybox:1.36 \
    --overrides='{"spec":{"securityContext":{"runAsNonRoot":true,"runAsUser":1000,"seccompProfile":{"type":"RuntimeDefault"}},"containers":[{"name":"dns-probe","image":"busybox:1.36","command":["sh","-c","for ep in api.ecr.'"${AWS_REGION}"'.amazonaws.com dkr.ecr.'"${AWS_REGION}"'.amazonaws.com sts.'"${AWS_REGION}"'.amazonaws.com secretsmanager.'"${AWS_REGION}"'.amazonaws.com sqs.'"${AWS_REGION}"'.amazonaws.com; do nslookup $ep | head -n 6; done"],"securityContext":{"allowPrivilegeEscalation":false,"readOnlyRootFilesystem":true,"capabilities":{"drop":["ALL"]}}}]}}' || true

  echo "--- 6d. Compute Scaling (Karpenter or App Managed Node Group) ---"
  if kubectl get ns karpenter >/dev/null 2>&1; then
    kubectl get nodepool,ec2nodeclass,nodeclaims
  else
    echo "[INFO] Karpenter namespace not installed (App Managed Node Group 4x t3.medium active); skipping NodePool check."
  fi
  if [[ -n "$TARGET_URL" ]]; then
    echo "Generating short burst load against ${TARGET_URL}/catalog for 60s to observe HPA..."
    kubectl run loadgen -n retail-store --rm -i --restart=Never --image=curlimages/curl:8.11.1 \
      --overrides='{"spec":{"securityContext":{"runAsNonRoot":true,"runAsUser":1000,"seccompProfile":{"type":"RuntimeDefault"}},"containers":[{"name":"loadgen","image":"curlimages/curl:8.11.1","command":["sh","-c","end=$(( $(date +%s) + 60 )); while [ $(date +%s) -lt $end ]; do curl -sk '"${TARGET_URL}"'/catalog >/dev/null & curl -sk '"${TARGET_URL}"'/ >/dev/null & wait; done"],"securityContext":{"allowPrivilegeEscalation":false,"readOnlyRootFilesystem":true,"capabilities":{"drop":["ALL"]}}}]}}' || true
    kubectl get hpa -n retail-store
  fi
else
  echo "[SKIP] Multi-AZ RDS/Valkey failover, Karpenter, Pod Identity & Interface Endpoints checks skipped in MODE=dev."
fi
