#!/usr/bin/env bash
set -euo pipefail

# Helper to print ClouDNS CNAME records (Host prefix + Points to) for ACM validation
# and ALB ingress traffic routing, along with verification commands.

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SEC_DIR="${ROOT_DIR}/iac/02-security-edge"
DOMAIN_NAME="${1:-${DOMAIN_NAME:-}}"

if [[ -z "$DOMAIN_NAME" ]] && [[ -f "${ROOT_DIR}/iac/envs/prod.tfvars" ]]; then
  DOMAIN_NAME=$(grep -E '^domain_name[[:space:]]*=' "${ROOT_DIR}/iac/envs/prod.tfvars" | sed -E 's/^[^"]*"([^"]*)".*/\1/' || true)
fi

ZONE_SUFFIX="retail-store-project.cloud-ip.cc."
if [[ -n "$DOMAIN_NAME" ]]; then
  BASE_ZONE="${DOMAIN_NAME#*.}"
  ZONE_SUFFIX="${BASE_ZONE}."
fi

echo "=== 1. ACM DNS Validation CNAME Record(s) (ClouDNS - keep for auto-renewal) ==="
if ACM_JSON=$(terraform -chdir="$SEC_DIR" output -json acm_validation_records 2>/dev/null) && [[ "$ACM_JSON" != "{}" && -n "$ACM_JSON" ]]; then
  if command -v jq >/dev/null 2>&1; then
    echo "$ACM_JSON" | jq -r --arg z "$ZONE_SUFFIX" 'to_entries[] |
      (.value.name | sub("\\." + ($z | gsub("\\."; "\\.")) + "$"; "") | sub("\\.$"; "")) as $host |
      "Domain: \(.key)\n  Type:      \(.value.type)\n  Host:      \($host)\n  Full Name: \(.value.name)\n  Points to: \(.value.value)\n  Verify:    dig CNAME \(.value.name) +short\n"'
  else
    python3 -c '
import json, sys
data = json.loads(sys.argv[1])
zone = sys.argv[2]
for dom, rec in data.items():
    full = rec["name"]
    host = full[:-len(zone)-1] if full.endswith("." + zone) else full.rstrip(".")
    print(f"Domain: {dom}\n  Type:      {rec[\"type\"]}\n  Host:      {host}\n  Full Name: {full}\n  Points to: {rec[\"value\"]}\n  Verify:    dig CNAME {full} +short\n")
' "$ACM_JSON" "$ZONE_SUFFIX" 2>/dev/null || echo "$ACM_JSON"
  fi
else
  echo "[INFO] No terraform output acm_validation_records found yet (run after 02-security-edge apply)."
fi

echo ""
echo "=== 2. Application Traffic CNAME Record (ClouDNS -> ALB DNS) ==="
ALB_DNS=$(kubectl get ingress retail-store-ui -n retail-store -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null || true)
ALB_DISPLAY="${ALB_DNS:-<ALB_DNS_NAME_FROM_KUBECTL_GET_INGRESS>}"
DOM_DISPLAY="${DOMAIN_NAME:-<DOMAIN_NAME>}"
HOST_PREFIX="${DOM_DISPLAY%%.*}"

echo "  Type:      CNAME"
echo "  Host:      ${HOST_PREFIX}"
echo "  Full Name: ${DOM_DISPLAY}"
echo "  Points to: ${ALB_DISPLAY}"
echo "  Verify DNS:  dig CNAME ${DOM_DISPLAY} +short"
echo "  Verify TLS:  curl -I https://${DOM_DISPLAY}"
