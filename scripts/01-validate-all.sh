#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_FILE="${ROOT_DIR}/docs/evidence/static-validation.log"
mkdir -p "$(dirname "$LOG_FILE")"

export TF_PLUGIN_CACHE_DIR="${TF_PLUGIN_CACHE_DIR:-/tmp/tf-plugin-cache}"
mkdir -p "$TF_PLUGIN_CACHE_DIR"

{
  echo "=========================================="
  echo "Static Validation Run: $(date -u '+%Y-%m-%dT%H:%M:%SZ')"
  echo "=========================================="
  echo ""

  echo "--- 1. Terraform Format Check ---"
  terraform -chdir="$ROOT_DIR" fmt -check -recursive iac
  echo "[PASS] terraform fmt -check -recursive iac"
  echo ""

  echo "--- 2. Terraform Init & Validate (6 Layers) ---"
  for layer in 00-bootstrap 01-network 02-security-edge 03-data 04-eks 05-platform-addons; do
    echo ">>> Layer: iac/${layer}"
    if [[ ! -d "${ROOT_DIR}/iac/${layer}/.terraform" ]]; then
      terraform -chdir="${ROOT_DIR}/iac/${layer}" init -backend=false -input=false -no-color >/dev/null
    fi
    terraform -chdir="${ROOT_DIR}/iac/${layer}" validate -no-color
  done
  echo ""

  echo "--- 3. Kustomize Manifest Rendering ---"
  for dir in gitops/bootstrap gitops/infrastructure gitops/apps/retail-store gitops/optional/aiops-guardian; do
    echo ">>> Kustomize: ${dir}"
    lines=$(kubectl kustomize "${ROOT_DIR}/${dir}" | wc -l)
    echo "[PASS] ${dir} rendered (${lines} lines)"
  done
  echo ""

  echo "--- 4. Optional Static Scanners ---"
  if command -v kubeconform >/dev/null 2>&1; then
    kubectl kustomize "${ROOT_DIR}/gitops/apps/retail-store" | kubeconform -strict -ignore-missing-schemas -summary
  else
    echo "[SKIP] kubeconform not installed"
  fi

  if command -v trivy >/dev/null 2>&1; then
    trivy config --severity HIGH,CRITICAL --exit-code 0 "${ROOT_DIR}"
  else
    echo "[SKIP] trivy not installed"
  fi

  echo ""
  echo "=== ALL REQUIRED STATIC CHECKS PASSED ==="
} | tee "$LOG_FILE"
