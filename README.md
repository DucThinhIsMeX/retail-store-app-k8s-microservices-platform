# Nền tảng Vận hành Microservices trên AWS EKS (2-AZ HA Production)

Dự án thuộc học phần **NT114.R11 - Đồ án chuyên ngành (HK1, 2026-2027)** — Trường Đại học Công nghệ Thông tin (UIT).
Ứng dụng mẫu: `aws-containers/retail-store-sample-app` (`v1.6.3`), triển khai theo kiến trúc **Production 2-AZ High Availability** tại vùng mặc định thực nghiệm **`us-east-1`** *(hỗ trợ chuyển sang vùng tùy chọn **`ap-southeast-1`** qua biến `aws_region` nếu triển khai cho người dùng tại Việt Nam)*.

## Cấu trúc thư mục

- `iac/00-bootstrap` → `iac/05-platform-addons`: Hạ tầng Terraform phân tầng 6 lớp (cấu hình thống nhất tại `iac/envs/prod.tfvars`).
- `gitops/bootstrap`: ArgoCD App-of-Apps điều phối AWS LBC, External Secrets Operator, Metrics Server, Cluster Autoscaler (`v1.36.2`), PLG Observability (`kube-prometheus-stack`, `grafana-community/loki`, `grafana/alloy`), và `retail-store`. *(Đã đóng gói sẵn `app-karpenter.yaml` cho cụm dùng EC2 Fleet/Spot.)*
- `gitops/infrastructure`: `ClusterSecretStore` (ESO), Helm values cho Loki (`TSDB v13` -> S3) & Grafana Alloy, và cấu hình Karpenter (`NodePool`/`EC2NodeClass`) tùy chọn.
- `gitops/apps/retail-store`: Manifests Kustomize cho 5 microservices (`ui`, `catalog`, `carts`, `checkout`, `orders`) kết nối Managed Services (`RDS MySQL`, `RDS PostgreSQL`, `SQS + DLQ`, `ElastiCache Valkey`, `DynamoDB`), `HPA`, `PDB`, `TopologySpreadConstraints`, `NetworkPolicy`, Pod Security `restricted`, và Ingress HTTPS TLS 1.3 + AWS WAFv2.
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

## Hướng dẫn triển khai Production (`us-east-1` mặc định)

```bash
export AWS_REGION=us-east-1   # Hoặc ap-southeast-1 nếu triển khai cho khu vực Việt Nam
export ENV=prod

# 1. Layer 00: Tạo (hoặc tái sử dụng) S3 bucket remote state
terraform -chdir=iac/00-bootstrap init
terraform -chdir=iac/00-bootstrap apply -var="environment=${ENV}" -var="aws_region=${AWS_REGION}"
export STATE_BUCKET=$(terraform -chdir=iac/00-bootstrap output -raw state_bucket_name)

# 2. Layers 01 -> 04: Network, Security/Edge (ACM + WAFv2 + ECR), Data/Messaging, EKS
for layer in 01-network 02-security-edge 03-data 04-eks; do
  terraform -chdir="iac/${layer}" init -reconfigure \
    -backend-config="bucket=${STATE_BUCKET}" \
    -backend-config="key=${ENV}/${layer}/terraform.tfstate" \
    -backend-config="region=${AWS_REGION}"
  if [[ "$layer" == "01-network" || "$layer" == "02-security-edge" ]]; then
    terraform -chdir="iac/${layer}" apply -var-file="../envs/${ENV}.tfvars"
  else
    terraform -chdir="iac/${layer}" apply -var-file="../envs/${ENV}.tfvars" -var="state_bucket=${STATE_BUCKET}"
  fi
done

# 3. Điền các giá trị thực tế từ terraform output vào GitOps manifests trước khi push/sync ArgoCD
# - app-lbc.yaml: vpcId <- terraform -chdir=iac/01-network output -raw vpc_id
# - 07-ingress.yaml: certificate-arn & wafv2-acl-arn <- terraform -chdir=iac/02-security-edge output
# - app-loki.yaml & loki-values.yaml: <ACCOUNT_ID> <- aws sts get-caller-identity --query Account --output text

# 4. Xuất bản ghi CNAME ACM validation (nếu dùng DNS ngoài như ClouDNS)
./scripts/03-print-dns-records.sh

# 5. Cập nhật kubeconfig & bootstrap ArgoCD (Layer 05)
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
./scripts/02-ha-test-suite.sh --mode prod --test-node-scale
```

## Hủy hạ tầng an toàn (Teardown)

```bash
export ENV=prod
export AWS_REGION=us-east-1
export STATE_BUCKET="retail-store-${ENV}-tfstate-<ACCOUNT_ID>"
./scripts/99-safe-destroy.sh
```
