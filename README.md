# Nền tảng Vận hành Microservices trên AWS EKS (2-AZ HA Production)

Dự án thuộc học phần **NT114.R11 - Đồ án chuyên ngành (HK1, 2026-2027)** — Trường Đại học Công nghệ Thông tin (UIT).
Ứng dụng mẫu: `aws-containers/retail-store-sample-app` (`v1.6.3`), triển khai theo mô hình AWS Cloud-Native 2-AZ High Availability trên vùng `ap-southeast-1`.

## Cấu trúc thư mục

- `iac/00-bootstrap` → `iac/05-platform-addons`: Hạ tầng Terraform phân tầng 6 lớp (tách riêng biến `iac/envs/dev.tfvars` và `iac/envs/prod.tfvars`).
- `gitops/bootstrap`: ArgoCD App-of-Apps quản lý add-ons và ứng dụng.
- `gitops/infrastructure`: Karpenter (`NodePool` ưu tiên ARM64 Graviton + Spot/On-Demand), `ClusterSecretStore` (ESO), cấu hình Loki S3 & OpenTelemetry Collector.
- `gitops/apps/retail-store`: Manifests Kustomize cho 5 microservices (`ui`, `catalog`, `carts`, `checkout`, `orders`) tích hợp Managed Services (`RDS MySQL`, `RDS PostgreSQL`, `SQS + DLQ`, `ElastiCache Valkey`, `DynamoDB`), `HPA`, `PDB`, `TopologySpreadConstraints`, `NetworkPolicy`, và Pod Security `restricted`.
- `gitops/optional/aiops-guardian`: Module AIOps tùy chọn (tách rời core HA, mặc định tắt).
- `scripts/`: Bộ script kiểm tra tiền điều kiện, validate tĩnh, kiểm thử HA/Security và teardown an toàn.

## Yêu cầu công cụ

- `terraform >= 1.10.0` (hỗ trợ native S3 state locking `use_lockfile = true`)
- `aws` CLI v2 (đã cấu hình credentials/SSO)
- `kubectl` (kèm Kustomize tích hợp)
- `helm` v3
- Tùy chọn: `trivy`, `kubeconform`, `jq`

## Kiểm tra tĩnh (trước khi deploy)

```bash
./scripts/00-preflight-check.sh
./scripts/01-validate-all.sh
```

Log kết quả kiểm tra tĩnh được lưu tại `docs/evidence/static-validation.log`.

## Hướng dẫn triển khai (Dev hoặc Prod)

> Thay `ENV=dev` bằng `ENV=prod` khi triển khai môi trường 2-AZ High Availability đầy đủ.

```bash
export AWS_REGION=ap-southeast-1
export ENV=dev

# 1. Layer 00: Tạo S3 bucket remote state
terraform -chdir=iac/00-bootstrap init
terraform -chdir=iac/00-bootstrap apply -var="environment=${ENV}"
export STATE_BUCKET=$(terraform -chdir=iac/00-bootstrap output -raw state_bucket_name)

# 2. Layers 01 -> 04: Network, Security/Edge, Data/Messaging, EKS
for layer in 01-network 02-security-edge 03-data 04-eks; do
  terraform -chdir="iac/${layer}" init \
    -backend-config="bucket=${STATE_BUCKET}" \
    -backend-config="key=${ENV}/${layer}/terraform.tfstate" \
    -backend-config="region=${AWS_REGION}"
  terraform -chdir="iac/${layer}" apply \
    -var-file="../envs/${ENV}.tfvars" \
    -var="state_bucket=${STATE_BUCKET}"
done

# 3. Cập nhật kubeconfig
aws eks update-kubeconfig --region "${AWS_REGION}" --name "retail-store-${ENV}-eks"

# 4. Layer 05: Bootstrap ArgoCD & App-of-Apps
terraform -chdir=iac/05-platform-addons init \
  -backend-config="bucket=${STATE_BUCKET}" \
  -backend-config="key=${ENV}/05-platform-addons/terraform.tfstate" \
  -backend-config="region=${AWS_REGION}"
terraform -chdir=iac/05-platform-addons apply \
  -var-file="../envs/${ENV}.tfvars" \
  -var="state_bucket=${STATE_BUCKET}"
```

## Kiểm thử HA & Bảo mật (sau khi deploy)

```bash
export ALB_URL="http://$(kubectl get ingress retail-store-ui -n retail-store -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')"
./scripts/02-ha-test-suite.sh
```

## Hủy hạ tầng an toàn (Teardown)

```bash
export ENV=dev
export STATE_BUCKET="retail-store-${ENV}-tfstate-<ACCOUNT_ID>"
./scripts/99-safe-destroy.sh
```
