# Nền tảng Vận hành Microservices trên AWS EKS (2-AZ HA Production)

Dự án thuộc học phần **NT114.R11 - Đồ án chuyên ngành (HK1, 2026-2027)** — Trường Đại học Công nghệ Thông tin (UIT).
Ứng dụng mẫu: `aws-containers/retail-store-sample-app` (`v1.6.3`), triển khai theo một kiến trúc **Production 2-AZ High Availability** chuẩn mực trên vùng `ap-southeast-1`.

## Cấu trúc thư mục

- `iac/00-bootstrap` → `iac/05-platform-addons`: Hạ tầng Terraform phân tầng 6 lớp (cấu hình thống nhất tại `iac/envs/prod.tfvars`).
- `gitops/bootstrap`: ArgoCD App-of-Apps điều phối AWS LBC, External Secrets Operator, Metrics Server, Karpenter (`1.15.5`), PLG Observability (`kube-prometheus-stack`, `grafana-community/loki`, `grafana/alloy`), và `retail-store`.
- `gitops/infrastructure`: Karpenter (`NodePool` ưu tiên ARM64 Graviton dòng non-burstable từ `4 vCPU` + `EC2NodeClass` pin AMI ID), `ClusterSecretStore` (ESO), và Helm values cho Loki (`TSDB v13` -> S3) & Grafana Alloy.
- `gitops/apps/retail-store`: Manifests Kustomize cho 5 microservices (`ui`, `catalog`, `carts`, `checkout`, `orders`) kết nối Managed Services (`RDS MySQL`, `RDS PostgreSQL`, `SQS + DLQ`, `ElastiCache Valkey`, `DynamoDB`), `HPA`, `PDB`, `TopologySpreadConstraints`, `NetworkPolicy` (EKS Pod Identity `169.254.170.23:80`, khóa chặt IMDS), Pod Security `restricted`, và Ingress HTTPS TLS 1.3 + AWS WAFv2.
- `scripts/`: `00-preflight-check.sh`, `01-validate-all.sh`, `02-ha-test-suite.sh`, `03-print-dns-records.sh`, `99-safe-destroy.sh`.

## Yêu cầu công cụ

- `terraform >= 1.10.0` (native S3 state locking `use_lockfile = true`)
- `aws` CLI v2, `kubectl`, `helm` v3, `kubeconform`, `trivy`

## Kiểm tra tĩnh (trước khi deploy)

```bash
./scripts/00-preflight-check.sh
./scripts/01-validate-all.sh
```

Log kết quả kiểm tra tĩnh lưu tại `docs/evidence/static-validation-prod.log`.

## Hướng dẫn triển khai Production (`ap-southeast-1`)

```bash
export AWS_REGION=ap-southeast-1
export ENV=prod

# 1. Layer 00: Tạo S3 bucket remote state
terraform -chdir=iac/00-bootstrap init
terraform -chdir=iac/00-bootstrap apply -var="environment=${ENV}"
export STATE_BUCKET=$(terraform -chdir=iac/00-bootstrap output -raw state_bucket_name)

# 2. Layers 01 -> 04: Network, Security/Edge (ACM + WAFv2 + ECR), Data/Messaging, EKS
for layer in 01-network 02-security-edge 03-data 04-eks; do
  terraform -chdir="iac/${layer}" init -reconfigure \
    -backend-config="bucket=${STATE_BUCKET}" \
    -backend-config="key=${ENV}/${layer}/terraform.tfstate" \
    -backend-config="region=${AWS_REGION}"
  if [[ "$layer" == "02-security-edge" ]]; then
    terraform -chdir="iac/${layer}" apply -var-file="../envs/${ENV}.tfvars"
  else
    terraform -chdir="iac/${layer}" apply -var-file="../envs/${ENV}.tfvars" -var="state_bucket=${STATE_BUCKET}"
  fi
done

# 3. Xuất bản ghi CNAME ACM validation (nếu dùng DNS ngoài như ClouDNS)
./scripts/03-print-dns-records.sh

# 4. Cập nhật kubeconfig & bootstrap ArgoCD (Layer 05)
aws eks update-kubeconfig --region "${AWS_REGION}" --name "retail-store-${ENV}-eks"
terraform -chdir=iac/05-platform-addons init -reconfigure \
  -backend-config="bucket=${STATE_BUCKET}" \
  -backend-config="key=${ENV}/05-platform-addons/terraform.tfstate" \
  -backend-config="region=${AWS_REGION}"
terraform -chdir=iac/05-platform-addons apply -var-file="../envs/${ENV}.tfvars" -var="state_bucket=${STATE_BUCKET}"
```

## Kiểm thử HA, PLG, TLS 1.3 & Bảo mật

```bash
export DOMAIN_URL="https://app.retail-store-project.cloud-ip.cc"
./scripts/02-ha-test-suite.sh --mode prod
```

## Hủy hạ tầng an toàn (Teardown)

```bash
export ENV=prod
export AWS_REGION=ap-southeast-1
export STATE_BUCKET="retail-store-${ENV}-tfstate-<ACCOUNT_ID>"
./scripts/99-safe-destroy.sh
```
