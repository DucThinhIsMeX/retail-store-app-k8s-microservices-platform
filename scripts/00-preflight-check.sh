#!/usr/bin/env bash
set -euo pipefail

echo "=== Preflight Check: CLI Tools ==="
for cmd in terraform aws kubectl helm git; do
  if command -v "$cmd" >/dev/null 2>&1; then
    echo "[OK] $cmd: $(command -v "$cmd")"
  else
    echo "[MISSING] $cmd is required"
    exit 1
  fi
done

for opt in kustomize trivy kubeconform jq shellcheck; do
  if command -v "$opt" >/dev/null 2>&1; then
    echo "[OK] $opt (optional): $(command -v "$opt")"
  else
    echo "[INFO] $opt (optional): not installed"
  fi
done

echo ""
echo "=== Preflight Check: Git Hygiene ==="
tracked_secrets=$(git ls-files | grep -E '(\.env|tfstate|\.pem$|\.key$)' || true)
if [[ -n "$tracked_secrets" ]]; then
  echo "[FAIL] Sensitive files are tracked by Git:"
  echo "$tracked_secrets"
  exit 1
else
  echo "[OK] No .env, tfstate, .pem, or .key files tracked in Git."
fi

echo ""
echo "=== Preflight Check: AWS Caller Identity ==="
if aws sts get-caller-identity --output table >/dev/null 2>&1; then
  aws sts get-caller-identity --query '{Account:Account,Arn:Arn}' --output table
else
  echo "[WARN] AWS credentials not active or invalid. Configure AWS SSO / profile before terraform apply."
fi
