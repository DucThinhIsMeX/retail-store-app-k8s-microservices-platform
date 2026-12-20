#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_FILE="${LOG_FILE:-/tmp/static-validation-prod.log}"
mkdir -p "$(dirname "$LOG_FILE")"

export TF_PLUGIN_CACHE_DIR="${TF_PLUGIN_CACHE_DIR:-/tmp/tf-plugin-cache}"
mkdir -p "$TF_PLUGIN_CACHE_DIR"

{
  echo "=========================================="
  echo "Production Static Validation Run: $(date -u '+%Y-%m-%dT%H:%M:%SZ')"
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

  echo "--- 3. Kustomize Rendering & kubeconform Strict Schema Validation ---"
  if ! command -v kubeconform >/dev/null 2>&1; then
    echo "[FAIL] kubeconform is required (not found in PATH)"
    exit 1
  fi
  for dir in \
    gitops/bootstrap \
    gitops/infrastructure \
    gitops/apps/retail-store; do
    echo ">>> Kustomize + kubeconform: ${dir}"
    rendered=$(kubectl kustomize "${ROOT_DIR}/${dir}")
    lines=$(printf '%s\n' "$rendered" | wc -l)
    printf '%s\n' "$rendered" | kubeconform -strict -ignore-missing-schemas -summary
    echo "[PASS] ${dir} rendered (${lines} lines) and passed kubeconform"
  done
  echo ""

  echo "--- 4. Helm Values Template & Schema Validation (Direct from ArgoCD Apps) ---"
  if ! helm repo list 2>/dev/null | grep -q "grafana-community"; then
    helm repo add grafana-community https://grafana-community.github.io/helm-charts --force-update >/dev/null
    helm repo update grafana-community >/dev/null
  fi
  echo ">>> Helm template + kubeconform: grafana-community/loki (22.6.0)"
  awk '/^      valuesObject:/{f=1; next} f && /^  [^ ]/{exit} f{print substr($0, 9)}' "${ROOT_DIR}/gitops/bootstrap/app-loki.yaml" \
    | helm template loki grafana-community/loki --version 22.6.0 -n monitoring -f - \
    | kubeconform -strict -ignore-missing-schemas -summary

  if ! helm repo list 2>/dev/null | grep -q "^grafana[[:space:]]"; then
    helm repo add grafana https://grafana.github.io/helm-charts --force-update >/dev/null
    helm repo update grafana >/dev/null
  fi
  echo ">>> Helm template + kubeconform: grafana/alloy (1.17.0)"
  awk '/^      valuesObject:/{f=1; next} f && /^  [^ ]/{exit} f{print substr($0, 9)}' "${ROOT_DIR}/gitops/bootstrap/app-alloy.yaml" \
    | helm template alloy grafana/alloy --version 1.17.0 -n monitoring -f - \
    | kubeconform -strict -ignore-missing-schemas -summary

  if ! helm repo list 2>/dev/null | grep -q "^autoscaler[[:space:]]"; then
    helm repo add autoscaler https://kubernetes.github.io/autoscaler --force-update >/dev/null
    helm repo update autoscaler >/dev/null
  fi
  echo ">>> Helm template + kubeconform: autoscaler/cluster-autoscaler (9.61.0)"
  awk '/^      valuesObject:/{f=1; next} f && /^  [^ ]/{exit} f{print substr($0, 9)}' "${ROOT_DIR}/gitops/bootstrap/app-cluster-autoscaler.yaml" \
    | helm template cluster-autoscaler autoscaler/cluster-autoscaler --version 9.61.0 -n kube-system -f - \
    | kubeconform -strict -ignore-missing-schemas -summary
  echo ""

  echo "--- 5. Trivy Security Config Scan (HIGH, CRITICAL) ---"
  if ! command -v trivy >/dev/null 2>&1; then
    echo "[FAIL] trivy is required (not found in PATH)"
    exit 1
  fi
  echo ">>> Trivy scan: iac/ (using .trivyignore for documented EKS public endpoint waiver)"
  trivy config --severity HIGH,CRITICAL --ignorefile "${ROOT_DIR}/.trivyignore" --exit-code 1 "${ROOT_DIR}/iac"
  echo ">>> Trivy scan: gitops/"
  trivy config --severity HIGH,CRITICAL --ignorefile "${ROOT_DIR}/.trivyignore" --exit-code 1 "${ROOT_DIR}/gitops"
  echo "[PASS] Trivy config scan passed with 0 unwaived HIGH/CRITICAL findings"
  echo ""

  echo "--- 6. Shell Script Syntax Check (bash -n) ---"
  for s in "${ROOT_DIR}"/scripts/*.sh; do
    bash -n "$s"
    echo "[PASS] bash -n $(basename "$s")"
  done

  echo ""
  echo "=== ALL PRODUCTION STATIC & SECURITY CHECKS PASSED ==="
} | tee "$LOG_FILE"
