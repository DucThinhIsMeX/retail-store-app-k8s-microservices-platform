# BÁO CÁO TỔNG KẾT ĐỒ ÁN CHUYÊN NGÀNH

---

## 1. Thông tin đề tài

| Hạng mục | Thông tin chi tiết |
| :--- | :--- |
| **Học phần** | NT114.R11 - Đồ án chuyên ngành (HK1, Năm học 2026-2027) |
| **Đề tài** | Nghiên cứu và xây dựng nền tảng vận hành ứng dụng microservices trên Kubernetes *(Building a Platform for Deploying and Operating Microservices on Kubernetes)* |
| **Giảng viên hướng dẫn** | ThS. Văn Thiên Luân |
| **Sinh viên thực hiện** | Đào Đức Thịnh (`23521495` - Chủ nhiệm đề tài) |
| | Nguyễn Bá Thiện (`23521480`) |
| **Ứng dụng mẫu** | `aws-containers/retail-store-sample-app` (`v1.6.3`) |
| **Kho mã nguồn (GitHub)** | `https://github.com/DucThinhIsMeX/plane-k8s-microservices-platform` |
| **Môi trường thiết kế chuẩn** | `ap-southeast-1` (2 AZ: `ap-southeast-1a`, `ap-southeast-1b`) trong `prod.tfvars` / `dev.tfvars` |
| **Môi trường triển khai thực tế** | **AWS Academy Learner Lab** — Vùng `us-east-1` (`us-east-1a`, `us-east-1b`), IAM `LabRole`, cấu hình `academy-dev.tfvars` |

---

## 2. Tóm tắt tổng quan và nâng cấp so với kiến trúc cũ

Quá trình tái cấu trúc toàn bộ mã nguồn (clean rebuild) và triển khai kiểm chứng từ A–Z nhằm loại bỏ các thành phần dư thừa, xung đột cấu hình và rủi ro bảo mật ở phiên bản cũ, hướng tới một kiến trúc **AWS Cloud-Native 2-AZ** chuẩn mực, tách biệt rạch ròi giữa thiết kế `prod.tfvars` (2-AZ HA Production), `dev.tfvars` và cấu hình tương thích thực tế trên **AWS Academy Learner Lab** (`academy-dev.tfvars`).

| Khía cạnh | Phiên bản cũ (Legacy) | Phiên bản mới (Clean Rebuild & Verified) |
| :--- | :--- | :--- |
| **Cấu trúc IaC** | Gộp chung, còn sót `terraform.tfstate` ở root và `IAC/infra/envs/dev` | Phân tầng 6 lớp độc lập (`00-bootstrap` → `05-platform-addons`), khóa state bằng S3 native (`use_lockfile = true` trên Terraform `>= 1.10`) |
| **Tách biệt môi trường** | Thiếu cơ chế toggle `dev` / `prod` nhất quán | Tách rõ `dev.tfvars`, `prod.tfvars` (`ap-southeast-1`) và `academy-dev.tfvars` (`us-east-1`, `use_lab_role = true`) |
| **Ingress & Edge** | NLB + NGINX Ingress + cert-manager gây phức tạp tầng proxy | **AWS Application Load Balancer (ALB)** (`target-type: ip`) tích hợp **AWS WAFv2** (chặn SQLi, XSS, LFI, Rate Limit) và tùy chọn ACM + Route 53 |
| **Compute & Autoscaling** | Cluster Autoscaler truyền thống, có thành phần Bastion/EC2 phụ | **System Managed Node Group** (`CriticalAddonsOnly=true:NoSchedule`) + **Karpenter** (tài khoản chuẩn) / **App Managed Node Group** (`use_lab_role = true` trên AWS Academy) |
| **Danh tính & Phân quyền** | `aws-auth` ConfigMap cũ, IRSA rời rạc | **EKS Access Entries** (`API` mode) + **EKS Pod Identity** (tài khoản chuẩn) / **IMDSv2 hop limit = 2 + `LabRole`** (AWS Academy) |
| **Lưu trữ dữ liệu** | Có thành phần in-cluster DB/Redis/RabbitMQ | 100% **AWS Managed Services** (RDS MySQL, RDS PostgreSQL, ElastiCache Valkey, DynamoDB, SQS + DLQ) đặt tại Isolated Subnets |
| **Bảo mật Git & Secret** | `.env` từng bị theo dõi trong Git index | Đã gỡ `.env` khỏi Git (`git rm --cached`), siết chặt `.gitignore`, đồng bộ secret qua **AWS Secrets Manager + ESO** |
| **AIOps (Tùy chọn)** | Gắn chặt vào luồng chính và phụ thuộc file `.env` cục bộ | Tách riêng sang `gitops/optional/aiops-guardian/`, mặc định tắt trong bootstrap, đọc secret qua `ExternalSecret` |

---

## 3. Phân tích kiến trúc AWS Cloud-Native 2-AZ HA

### 3.1. Sơ đồ kiến trúc tổng thể

```mermaid
flowchart TB
    User["Người dùng / Client"] --> WAF["AWS WAFv2 (Common + BadInputs + SQLi + RateLimit)"]
    WAF --> ALB["Application Load Balancer (Public Subnets, 2 AZ)"]

    subgraph VPC["VPC 10.0.0.0/16 (2 Availability Zones)"]
        subgraph Pub["Public Subnets (/20 x 2 AZ)"]
            ALB
            NAT["NAT Gateway (1 ở dev, 2 ở prod)"]
        end

        subgraph Priv["Private App Subnets (/19 x 2 AZ) - EKS Worker Nodes"]
            UI["ui :8080"]
            Catalog["catalog :8080"]
            Carts["carts :8080"]
            Checkout["checkout :8080"]
            Orders["orders :8080"]
            ESO["External Secrets Operator"]
            Prom["Prometheus / Grafana / Alertmanager"]
        end

        subgraph Data["Isolated Data Subnets (/20 x 2 AZ) - Route Local Only"]
            RDSMySQL["RDS for MySQL 8.0 (Multi-AZ ở prod)"]
            RDSPG["RDS for PostgreSQL 16 (Multi-AZ ở prod)"]
            Valkey["ElastiCache for Valkey 7.2 (TLS + Auth)"]
        end

        VPCE_GW["VPC Gateway Endpoints (S3, DynamoDB)"]
        VPCE_IF["VPC Interface Endpoints (ECR, STS, SM, SQS - prod)"]
    end

    ALB --> UI
    UI --> Catalog
    UI --> Carts
    UI --> Checkout
    UI --> Orders
    Checkout --> Orders

    Catalog -->|3306| RDSMySQL
    Orders -->|5432| RDSPG
    Checkout -->|6379 TLS| Valkey
    Carts -->|Pod Identity / LabRole| VPCE_GW --> DDB["Amazon DynamoDB (PITR + KMS)"]
    Orders -->|Pod Identity / LabRole| SQS["Amazon SQS + DLQ (KMS)"]
    ESO -->|Pod Identity / LabRole| SM["AWS Secrets Manager"]
```

### 3.2. Bảng ánh xạ Microservices (`v1.6.3`) sang AWS Managed Services

Toàn bộ tên biến môi trường, cổng kết nối, đường dẫn kiểm tra sức khỏe (`/health`, `/actuator/health/readiness`) và tên image được kiểm chứng trực tiếp từ mã nguồn gốc `aws-containers/retail-store-sample-app` tag `v1.6.3` và xác nhận chạy thực tế trên cluster:

| Microservice | Image (`v1.6.3`) | Cổng & Probe | AWS Managed Service | Cơ chế xác thực & Kết nối |
| :--- | :--- | :--- | :--- | :--- |
| `ui` | `public.ecr.aws/aws-containers/retail-store-sample-ui:1.6.3` | `8080`, `/actuator/health/readiness` | Application Load Balancer + WAFv2 | Gọi nội bộ qua ClusterIP (`catalog`, `carts`, `checkout`, `orders`) |
| `catalog` | `public.ecr.aws/aws-containers/retail-store-sample-catalog:1.6.3` | `8080`, `/health` | Amazon RDS for MySQL 8.0 (`gp3`, KMS) | Biến `RETAIL_CATALOG_PERSISTENCE_*` đồng bộ từ Secrets Manager qua ESO |
| `carts` | `public.ecr.aws/aws-containers/retail-store-sample-cart:1.6.3` | `8080`, `/actuator/health/readiness` | Amazon DynamoDB (`PAY_PER_REQUEST`, PITR, GSI `idx_global_customerId`) | EKS Pod Identity (chuẩn) / IMDSv2 `LabRole` (AWS Academy) + DynamoDB Gateway Endpoint |
| `checkout` | `public.ecr.aws/aws-containers/retail-store-sample-checkout:1.6.3` | `8080`, `/health` | Amazon ElastiCache for Valkey 7.2 (TLS + `auth_token`) | Biến `RETAIL_CHECKOUT_PERSISTENCE_REDIS_URL` (`rediss://...`) qua ESO |
| `orders` | `public.ecr.aws/aws-containers/retail-store-sample-orders:1.6.3` | `8080`, `/actuator/health/readiness` | Amazon RDS for PostgreSQL 16 + Amazon SQS (+ DLQ) | DB credentials qua ESO; SQS (`RETAIL_ORDERS_MESSAGING_PROVIDER=sqs`) qua Pod Identity / `LabRole` |

### 3.3. Lý do chọn Amazon SQS thay Amazon MQ RabbitMQ trên kiến trúc 2 AZ

Trong `retail-store-sample-app` (`v1.6.3`), dịch vụ `orders` hỗ trợ `in-memory`, `rabbitmq` và `sqs` thông qua `RETAIL_ORDERS_MESSAGING_PROVIDER` (xác minh tại `SqsMessagingConfig.java`). Khi thiết kế hạ tầng 2 AZ, nhóm lựa chọn **Amazon SQS kết hợp Dead-Letter Queue (DLQ, `maxReceiveCount = 3`)** thay vì Amazon MQ for RabbitMQ vì các lý do kỹ thuật sau:

1. **Bài toán Quorum trên 2 AZ:** Amazon MQ for RabbitMQ không có chế độ Active/Standby 2-AZ mà chỉ hỗ trợ Single-instance (1 AZ, không HA) hoặc Cluster 3 broker. Nếu ép triển khai cụm 3 broker vào 2 AZ (2 broker ở AZ-A, 1 broker ở AZ-B), khi AZ-A gặp sự cố sẽ mất 2/3 node, dẫn đến mất quorum và gián đoạn hoàn toàn hàng đợi.
2. **Độ sẵn sàng mặc định Multi-AZ của SQS:** Amazon SQS là dịch vụ serverless được AWS phân tán dữ liệu trên nhiều AZ trong region theo mặc định, không cần quản lý broker, không có điểm nghẽn quorum khi 1 AZ mất kết nối.
3. **Bảo mật & Chi phí:** SQS hỗ trợ mã hóa SSE-KMS, truy cập không cần static credential và tính phí theo lượng thông điệp thực tế.

---

## 4. Thiết kế chi tiết từng tầng và thích ứng AWS Academy

### 4.1. Tầng Mạng (`iac/01-network`)
- **VPC `10.0.0.0/16`:** 6 subnet trên 2 AZ (`Public /20`, `Private App /19`, `Isolated Data /20`), giữ nguyên `10.0.128.0/17` cho mở rộng tương lai. Isolated Data Subnets chỉ có tuyến `local`.
- **NAT Gateway & VPC Endpoints:** Bật `single_nat_gateway = true` ở `dev` / `academy-dev` (1 NAT GW) và `false` ở `prod` (2 NAT GW độc lập trên 2 AZ). Gateway Endpoints (S3, DynamoDB) miễn phí; Interface Endpoints bật qua `enable_interface_endpoints`. VPC Flow Logs gửi CloudWatch Logs.

### 4.2. Tầng Bảo mật & Biên (`iac/02-security-edge`)
- **KMS:** Hai khóa KMS có xoay vòng tự động (`eks` cho Kubernetes Secrets và `data` cho RDS, Valkey, DynamoDB, SQS, S3, Secrets Manager).
- **AWS WAFv2 (`REGIONAL`):** Gắn trực tiếp vào ALB thông qua annotation `alb.ingress.kubernetes.io/wafv2-acl-arn`, gồm 4 rule: `AWSManagedRulesCommonRuleSet`, `AWSManagedRulesKnownBadInputsRuleSet`, `AWSManagedRulesSQLiRuleSet`, và `RateLimitPerIP` (2000 req/5 phút/IP).
- **ACM & Route 53 (Tùy chọn):** Khi `domain_name` để trống (chế độ lab), ALB chạy HTTP cổng 80; khi gắn tên miền thật, cấu hình tự cấp chứng chỉ ACM và bật HTTPS TLS 1.3.

### 4.3. Tầng Dữ liệu & Nhắn tin (`iac/03-data`)
- **RDS MySQL 8.0 (`catalog`) & RDS PostgreSQL 16 (`orders`):** Lưu trữ `gp3` mã hóa KMS, sao lưu 7 ngày, Security Group chỉ mở `3306`/`5432` từ Private App Subnets, bật `apply_immediately = true` và mật khẩu `catalog_db` dùng ký tự chữ-số (`special = false`) để tương thích bộ phân tích DSN của ứng dụng Go.
- **ElastiCache for Valkey 7.2 (`checkout`):** Bật TLS (`transit_encryption_enabled = true`), mã hóa KMS tại chỗ và `auth_token` 32 ký tự lưu trong Secrets Manager.
- **DynamoDB (`carts`) & SQS (`orders`):** DynamoDB `PAY_PER_REQUEST`, PITR, GSI `idx_global_customerId`; SQS + DLQ (`maxReceiveCount = 3`) mã hóa KMS.

### 4.4. Tầng Compute & EKS (`iac/04-eks`)
- **Amazon EKS `1.36` (`v1.36.7-eks-609cc31`):** Chế độ `authentication_mode = "API"`, bật đủ 5 loại Control Plane Logs và mã hóa KMS cho Kubernetes Secrets.
- **Core Add-ons:** `vpc-cni` (bật `ENABLE_PREFIX_DELEGATION` và `enableNetworkPolicy`), `coredns` (2 replicas phân tán 2 AZ), `kube-proxy`, `aws-ebs-csi-driver` (`gp3` mặc định), `eks-pod-identity-agent`.
- **Phân tách chế độ IAM chuẩn vs AWS Academy (`use_lab_role`):**
  - Trên tài khoản AWS chuẩn (`use_lab_role = false`): Terraform tạo đầy đủ IAM Role riêng cho Cluster, System Node Group, Karpenter và 7 EKS Pod Identity associations.
  - Trên **AWS Academy Learner Lab (`use_lab_role = true`)**: Do chính sách của AWS Academy chặn `iam:CreateRole`, `iam:CreateInstanceProfile`, `ec2:CreateFleet`, `ec2:DescribeSpotPriceHistory` và `pricing:GetProducts`, tầng `04-eks` tự động sử dụng `LabRole` và khởi tạo **App Managed Node Group** (`retail-store-dev-app`, 2 node `t3.medium` trên 2 AZ với `LaunchTemplate` đặt `HttpPutResponseHopLimit = 2`) để các pod ứng dụng và `ebs-csi-controller` lấy thông tin xác thực qua IMDSv2 an toàn.

### 4.5. Tầng GitOps, Bảo mật Workload & Observability (`iac/05-platform-addons` & `gitops/`)
- **ArgoCD App-of-Apps:** Quản lý đồng bộ theo `sync-wave`: `aws-load-balancer-controller` (`1.11.0`), `external-secrets` (`0.12.1`), `metrics-server` (`3.12.2`), `infrastructure-configs`, `observability-prometheus` (`kube-prometheus-stack` `67.4.0`), và `retail-store`.
- **Bảo mật & Chống chịu trên Namespace `retail-store`:**
  - Pod Security Admission `enforce: restricted` (`runAsNonRoot: true`, `runAsUser: 1000`, `readOnlyRootFilesystem: true`, `allowPrivilegeEscalation: false`, `capabilities.drop: ["ALL"]`, `seccompProfile: RuntimeDefault`).
  - `HPA` (`minReplicas: 2`, `maxReplicas: 6`, CPU `70%`), `PDB` (`minAvailable: 1`), `topologySpreadConstraints` (`topology.kubernetes.io/zone`, `maxSkew: 1`), `startupProbe`/`readinessProbe`/`livenessProbe`, và `NetworkPolicy` `default-deny-all` + allowlist tối thiểu (bao gồm egress `169.254.169.254:80` cho riêng `carts` và `orders` khi dùng IMDSv2 `LabRole`).
- **AIOps Guardian (Tùy chọn):** Đặt tại `gitops/optional/aiops-guardian/`, mặc định tắt trong `gitops/bootstrap/kustomization.yaml`.

---

## 5. Bảng kiểm chuẩn trạng thái thực tế

Kết quả kiểm tra tĩnh lưu tại [`docs/evidence/static-validation.log`](docs/evidence/static-validation.log); kết quả triển khai AWS và kiểm chứng runtime lưu tại [`docs/evidence/aws-academy-dev-deploy.log`](docs/evidence/aws-academy-dev-deploy.log) và [`docs/evidence/ha-security-test.log`](docs/evidence/ha-security-test.log).

| Thành phần | Đã kiểm tra tĩnh | Đã deploy AWS (`academy-dev`) | Đã verify runtime | Bằng chứng |
| :--- | :--- | :--- | :--- | :--- |
| `iac/00-bootstrap` | Đạt (`fmt` + `validate`) | Đã deploy (`retail-store-dev-tfstate-302913438297`) | Đã xác nhận (lưu state 5 layer) | `docs/evidence/aws-academy-dev-deploy.log` |
| `iac/01-network` | Đạt (`fmt` + `validate`) | Đã deploy (24 tài nguyên, `vpc-0553429dc0f69a392`) | Đã xác nhận (2 AZ, NAT GW, Gateway VPCE) | `docs/evidence/aws-academy-dev-deploy.log` |
| `iac/02-security-edge` | Đạt (`fmt` + `validate`) | Đã deploy (2 KMS key + WAFv2 WebACL) | Đã xác nhận (WAF gắn ALB, chặn `403`) | `docs/evidence/ha-security-test.log` |
| `iac/03-data` | Đạt (`fmt` + `validate`) | Đã deploy (RDS MySQL/PG, Valkey, DynamoDB, SQS+DLQ, SM) | Đã xác nhận (cả 5 microservices kết nối thành công) | `docs/evidence/aws-academy-dev-deploy.log` |
| `iac/04-eks` | Đạt (`fmt` + `validate`) | Đã deploy (`retail-store-dev-eks` `1.36`, 4 nodes 2-AZ) | Đã xác nhận (4/4 nodes `Ready`, Core Add-ons `Running`) | `docs/evidence/ha-security-test.log` |
| `iac/05-platform-addons` | Đạt (`fmt` + `validate`) | Đã deploy (`gp3` default, ArgoCD `7/7` pods) | Đã xác nhận (`platform-bootstrap` `Synced/Healthy`) | `docs/evidence/aws-academy-dev-deploy.log` |
| `gitops/bootstrap` & `infrastructure` | Đạt (`kubectl kustomize`) | Đã deploy qua ArgoCD (LBC, ESO, Metrics Server, Secrets) | Đã xác nhận (`3/3` `ExternalSecret` `SecretSynced`) | `docs/evidence/aws-academy-dev-deploy.log` |
| `observability-prometheus` | Đạt (`kubectl kustomize`) | Đã deploy (`kube-prometheus-stack` `67.4.0`) | Đã xác nhận (Prometheus, Grafana, Alertmanager chạy) | `docs/evidence/ha-security-test.log` |
| `gitops/apps/retail-store` | Đạt (`kubectl kustomize`) | Đã deploy (`Synced/Healthy`, ALB + WAFv2) | Đã xác nhận (`10/10` pods `1/1 Running`, `HTTP 200`) | `docs/evidence/ha-security-test.log` |
| `karpenter` | Đạt (`kubectl kustomize`) | Đã thử trên AWS Academy (`1.15.0`) | Bị chặn bởi SCP `ec2:CreateFleet` (dùng App Node Group thay thế) | Mục 8 (Nhật ký lỗi) |
| `gitops/optional/aiops-guardian` | Đạt (`kubectl kustomize`) | Chưa deploy (mặc định tắt) | Chưa áp dụng | `docs/evidence/static-validation.log` |
| `kubeconform` & `trivy` | Bỏ qua (chưa cài CLI cục bộ) | Không áp dụng | Cấu hình chạy trên GitHub Actions | `.github/workflows/ci.yml` |

---

## 6. Kết quả kiểm thử HA và Bảo mật thực tế

Toàn bộ các bài kiểm thử dưới đây được thực thi trực tiếp trên cụm EKS `retail-store-dev-eks` tại `us-east-1` (`ALB`: `http://k8s-retailst-retailst-eb5c2f3785-182872250.us-east-1.elb.amazonaws.com`), lưu chi tiết tại [`docs/evidence/ha-security-test.log`](docs/evidence/ha-security-test.log):

| Kịch bản kiểm thử | Mục tiêu kỳ vọng | Kết quả đo thực tế |
| :--- | :--- | :--- |
| 1. Pod Security Admission (`restricted`) | Pod `privileged: true` bị API server từ chối | **Đạt:** API server từ chối ngay khi dry-run (`[PASS] Privileged pod rejected`). |
| 2. HPA & PDB & Topology Spread | Cả 5 microservices có `PDB minAvailable=1`, `HPA` đọc được CPU thực tế | **Đạt:** `5/5` PDB `allowedDisruptions=1`; HPA đọc CPU thực tế (`carts 1%`, `catalog 1%`, `checkout 8%`, `orders 2%`, `ui 2%` / `70%`). |
| 3. Drain 1 AZ (`us-east-1a`, node `ip-10-0-46-113.ec2.internal`) | Dịch vụ không gián đoạn; các pod sống tại `us-east-1b` và phục hồi đủ replica sau khi node trở lại | **Đạt có ghi chú:** Trong lúc drain `us-east-1a`, cả 5 services vẫn giữ `>= 1` pod `Running` trên `us-east-1b` (`carts 2/2`, `checkout 2/2`, `orders 2/2`, `catalog 1/2`, `ui 1/2`). Hai replica dự phòng (`catalog`, `ui`) ở trạng thái `Pending` do giới hạn CPU trên 1 node `t3.medium` đơn lẻ (vì AWS Academy chặn Karpenter scale thêm node). Sau khi uncordon `us-east-1a`, toàn bộ `10/10` pods phục hồi `1/1 Running`. |
| 4. RDS & ElastiCache Multi-AZ Failover | Chuyển sang standby ở AZ còn lại không mất dữ liệu | **Bỏ qua có chủ đích:** `academy-dev.tfvars` cấu hình Single-AZ (`rds_multi_az = false`, `valkey_num_cache_clusters = 1`) để tiết kiệm ngân sách Lab; kịch bản này áp dụng khi chạy `prod.tfvars`. |
| 5. End-to-End Web UI & Catalog | Truy cập trang chủ và danh mục sản phẩm đọc từ RDS MySQL | **Đạt:** `GET /` trả `HTTP 200`, `GET /catalog` trả `HTTP 200` (render đầy đủ giao diện `Demo Store`). |
| 6. AWS WAFv2 Protection | Chặn tấn công SQLi, XSS, LFI với mã `403 Forbidden` | **Đạt:** SQLi (`?id=1' OR '1'='1`) → **`HTTP 403`**; XSS (`?q=<script>alert(1)</script>`) → **`HTTP 403`**; LFI (`?file=../../../../etc/passwd`) → **`HTTP 403`**. |

---

## 7. Ước tính chi phí (`dev` vs `prod`) và Teardown an toàn

### 7.1. Bảng ước tính chi phí tham khảo (`ap-southeast-1` / `us-east-1`)

> *Lưu ý: Các con số dưới đây là ước tính tham khảo cho 1 tháng chạy liên tục (730 giờ), chưa bao gồm lưu lượng truyền tải dữ liệu ra ngoài (Data Transfer Out) biến động theo tải thực tế.*

| Thành phần | Chế độ `dev` / `academy-dev` | Ước tính `dev` (/tháng) | Chế độ `prod.tfvars` (2-AZ HA) | Ước tính `prod` (/tháng) |
| :--- | :--- | :--- | :--- | :--- |
| EKS Control Plane | 1 cluster | ~\$73 | 1 cluster | ~\$73 |
| NAT Gateway | 1 NAT GW | ~\$33–\$43 | 2 NAT GW (2 AZ) | ~\$66–\$86 |
| VPC Interface Endpoints | Tắt (`false`) | \$0 | 5 endpoints x 2 AZ | ~\$73 |
| System + App Nodes | 4 x `t3.medium` (hoặc 2 system + Karpenter) | ~\$90–\$120 | 2 system + Karpenter `c7g`/`m7g` | ~\$130–\$190 |
| RDS MySQL + PostgreSQL | 2 x `db.t4g.micro` Single-AZ | ~\$25–\$28 | 2 x `db.t4g.small` Multi-AZ | ~\$105–\$110 |
| ElastiCache Valkey | 1 x `cache.t4g.micro` | ~\$12–\$13 | 2 x `cache.t4g.small` Multi-AZ | ~\$48–\$52 |
| ALB + WAFv2 + S3 + SQS + DynamoDB | Lưu lượng lab thấp | ~\$25–\$35 | Lưu lượng chuẩn | ~\$35–\$55 |
| **Tổng ước tính** | | **~\$258 – \$312 / tháng** | | **~\$530 – \$639 / tháng** |

### 7.2. Hướng dẫn hủy hạ tầng an toàn (Teardown)

Để tránh lỗi kẹt Security Group / ENI do ALB chưa được giải phóng trước khi Terraform xóa VPC, luôn thực thi script `scripts/99-safe-destroy.sh`:

```bash
export ENV=dev
export AWS_REGION=us-east-1
export STATE_BUCKET="retail-store-dev-tfstate-302913438297"
./scripts/99-safe-destroy.sh
```

---

## 8. Nhật ký lỗi đã gặp và cách xử lý thực tế

| STT | Vấn đề phát hiện trong quá trình rebuild & deploy | Nguyên nhân gốc rễ | Cách xử lý đã thực hiện |
| :--- | :--- | :--- | :--- |
| 1 | `00-preflight-check.sh` báo `.env` đang bị tracked trong Git | Phiên bản cũ commit `.env` lên Git index | Chạy `git rm --cached .env` để gỡ khỏi Git index mà vẫn giữ nguyên file trên đĩa; cập nhật `.gitignore` chặt chẽ. |
| 2 | AWS Academy chặn `ap-southeast-1`, `iam:CreateRole`, `s3:GetBucketObjectLockConfiguration` | Chính sách SCP sandbox của AWS Academy Learner Lab | Chuyển sang `us-east-1`, bổ sung chế độ `use_lab_role = true` dùng `LabRole`, bỏ qua `aws_s3_bucket` Loki ở mode Academy và bật versioning bucket state qua AWS CLI. |
| 3 | `ebs-csi-controller` `CrashLoopBackOff` với lỗi IMDS `401` | EKS Managed Node Group mặc định `HttpPutResponseHopLimit = 1`, pod không đọc được `LabRole` qua IMDSv2 | Đặt `HttpPutResponseHopLimit = 2` qua Launch Template (và cập nhật 2 node system đang chạy); mở egress `169.254.169.254:80` trong `NetworkPolicy` cho `carts` & `orders`. |
| 4 | Karpenter `1.1.1` panic `not compatible with K8s version 1.36`; sau khi nâng `1.15.0` bị lỗi `CreateFleetAuthCheckFailed` | Karpenter `1.1.1` không hỗ trợ K8s `1.36`; đồng thời AWS Academy SCP chặn `ec2:CreateFleet`, `ec2:DescribeSpotPriceHistory`, `pricing:GetProducts` | Nâng Karpenter lên `1.15.0` và cấu hình `instanceProfile: LabInstanceProfile` cho tài khoản chuẩn; riêng AWS Academy (`use_lab_role = true`) bổ sung **App Managed Node Group** (`retail-store-dev-app`) thay thế để đảm bảo hoạt động thực tế. |
| 5 | `catalog` (Go) lỗi `MySQL Error 1045 Access denied` | Hàm `fmt.Sprintf` tạo DSN MySQL của `catalog` `v1.6.3` không thoát ký tự đặc biệt trong `random_password` và `apply_immediately` mặc định là `false` | Đặt `special = false` cho `random_password.catalog_db` và `apply_immediately = true` trên RDS, force-sync `ExternalSecret` và rollout restart `catalog` thành công (`2/2`). |
| 6 | Probe SQLi qua ALB ban đầu trả về `HTTP 200` | WebACL chỉ có `CommonRuleSet` + `KnownBadInputsRuleSet`, chưa bật `AWSManagedRulesSQLiRuleSet` | Bổ sung `AWSManagedRulesSQLiRuleSet` vào `iac/02-security-edge/main.tf` và `apply` lại; xác nhận WAF chặn SQLi, XSS và LFI đều trả về `HTTP 403`. |
| 7 | `HPA` hiển thị `cpu: <unknown>/70%` | Thiếu `metrics-server` trên cụm EKS | Bổ sung `gitops/bootstrap/app-metrics-server.yaml` (`3.12.2`); xác nhận `kubectl top nodes` và cả 5 HPA đọc được chỉ số CPU thực tế. |
