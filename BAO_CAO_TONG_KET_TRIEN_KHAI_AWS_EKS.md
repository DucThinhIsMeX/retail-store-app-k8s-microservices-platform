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
| **Vùng triển khai (AWS Region)** | `ap-southeast-1` (2 Availability Zones: `ap-southeast-1a`, `ap-southeast-1b`) |

---

## 2. Tóm tắt tổng quan và nâng cấp so với kiến trúc cũ

Quá trình tái cấu trúc toàn bộ mã nguồn (clean rebuild) nhằm loại bỏ các thành phần dư thừa, xung đột cấu hình và rủi ro bảo mật ở phiên bản cũ, hướng tới một kiến trúc **AWS Cloud-Native 2-AZ High Availability** chuẩn mực, tách biệt rạch ròi môi trường `dev` (tối ưu chi phí thử nghiệm) và `prod` (sẵn sàng cao 2-AZ).

| Khía cạnh | Phiên bản cũ (Legacy) | Phiên bản mới (Clean Rebuild) |
| :--- | :--- | :--- |
| **Cấu trúc IaC** | Gộp chung, còn sót `terraform.tfstate` ở root và `IAC/infra/envs/dev` | Phân tầng 6 lớp độc lập (`00-bootstrap` → `05-platform-addons`), khóa state bằng S3 native (`use_lockfile = true` trên Terraform `>= 1.10`) |
| **Tách biệt môi trường** | Thiếu cơ chế toggle `dev` / `prod` nhất quán | Tách rõ `iac/envs/dev.tfvars` và `iac/envs/prod.tfvars` (NAT GW, Interface Endpoints, Multi-AZ RDS, Valkey Replication) |
| **Ingress & Edge** | NLB + NGINX Ingress + cert-manager gây phức tạp tầng proxy | **AWS Application Load Balancer (ALB)** (`target-type: ip`) kết hợp **AWS WAFv2** và tùy chọn **ACM + Route 53** |
| **Compute & Autoscaling** | Cluster Autoscaler truyền thống, có thành phần Bastion/EC2 phụ | **System Managed Node Group** (taint `CriticalAddonsOnly=true:NoSchedule`) + **Karpenter** ưu tiên ARM64 Graviton (`c7g`/`m7g`/`t4g`) với Spot/On-Demand |
| **Danh tính & Phân quyền** | `aws-auth` ConfigMap cũ, IRSA rời rạc | **EKS Access Entries** (`API` mode) và **EKS Pod Identity** (`pods.eks.amazonaws.com`) |
| **Lưu trữ dữ liệu** | Có thành phần in-cluster DB/Redis/RabbitMQ | 100% **AWS Managed Services** (RDS MySQL, RDS PostgreSQL, ElastiCache Valkey, DynamoDB, SQS + DLQ) đặt tại Isolated Subnets |
| **Bảo mật Git & Secret** | `.env` từng bị theo dõi trong Git index | Đã gỡ `.env` khỏi Git (`git rm --cached`), siết chặt `.gitignore`, đồng bộ secret qua **AWS Secrets Manager + ESO** |
| **AIOps (Tùy chọn)** | Gắn chặt vào luồng chính và phụ thuộc file `.env` cục bộ | Tách riêng sang `gitops/optional/aiops-guardian/`, mặc định tắt trong bootstrap, đọc secret qua `ExternalSecret` |

---

## 3. Phân tích kiến trúc AWS Cloud-Native 2-AZ HA

### 3.1. Sơ đồ kiến trúc tổng thể

```mermaid
flowchart TB
    User["Người dùng / Client"] --> WAF["AWS WAFv2 (Common + BadInputs + RateLimit)"]
    WAF --> ALB["Application Load Balancer (Public Subnets, 2 AZ)"]

    subgraph VPC["VPC 10.0.0.0/16 (ap-southeast-1a, ap-southeast-1b)"]
        subgraph Pub["Public Subnets (/20 x 2 AZ)"]
            ALB
            NAT["NAT Gateway (1 ở dev, 2 ở prod)"]
        end

        subgraph Priv["Private App Subnets (/19 x 2 AZ) - EKS & Karpenter"]
            UI["ui :8080"]
            Catalog["catalog :8080"]
            Carts["carts :8080"]
            Checkout["checkout :8080"]
            Orders["orders :8080"]
            ESO["External Secrets Operator"]
            Loki["Loki / Prometheus / OTel"]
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
    Carts -->|Pod Identity| VPCE_GW --> DDB["Amazon DynamoDB (PITR + KMS)"]
    Orders -->|Pod Identity| SQS["Amazon SQS + DLQ (KMS)"]
    ESO -->|Pod Identity| SM["AWS Secrets Manager"]
    Loki -->|Pod Identity| VPCE_GW --> S3["Amazon S3 (Loki Logs)"]
```

### 3.2. Bảng ánh xạ Microservices (`v1.6.3`) sang AWS Managed Services

Toàn bộ tên biến môi trường, cổng kết nối, đường dẫn kiểm tra sức khỏe (`/health`, `/actuator/health/readiness`) và tên image được kiểm chứng trực tiếp từ mã nguồn gốc `aws-containers/retail-store-sample-app` tag `v1.6.3`:

| Microservice | Image (`v1.6.3`) | Cổng & Probe | AWS Managed Service | Cơ chế xác thực & Kết nối |
| :--- | :--- | :--- | :--- | :--- |
| `ui` | `public.ecr.aws/aws-containers/retail-store-sample-ui:1.6.3` | `8080`, `/actuator/health/readiness` | Application Load Balancer + WAFv2 | Gọi nội bộ qua ClusterIP (`catalog`, `carts`, `checkout`, `orders`) |
| `catalog` | `public.ecr.aws/aws-containers/retail-store-sample-catalog:1.6.3` | `8080`, `/health` | Amazon RDS for MySQL 8.0 (`gp3`, KMS) | Biến `RETAIL_CATALOG_PERSISTENCE_*` đồng bộ từ Secrets Manager qua ESO |
| `carts` | `public.ecr.aws/aws-containers/retail-store-sample-cart:1.6.3` | `8080`, `/actuator/health/readiness` | Amazon DynamoDB (`PAY_PER_REQUEST`, PITR, GSI `idx_global_customerId`) | EKS Pod Identity (`carts` SA) + DynamoDB Gateway Endpoint |
| `checkout` | `public.ecr.aws/aws-containers/retail-store-sample-checkout:1.6.3` | `8080`, `/health` | Amazon ElastiCache for Valkey 7.2 (TLS + `auth_token`) | Biến `RETAIL_CHECKOUT_PERSISTENCE_REDIS_URL` (`rediss://...`) qua ESO |
| `orders` | `public.ecr.aws/aws-containers/retail-store-sample-orders:1.6.3` | `8080`, `/actuator/health/readiness` | Amazon RDS for PostgreSQL 16 + Amazon SQS (+ DLQ) | DB credentials qua ESO; SQS qua EKS Pod Identity (`orders` SA) |

### 3.3. Lý do chọn Amazon SQS thay Amazon MQ RabbitMQ trên kiến trúc 2 AZ

Trong `retail-store-sample-app` (`v1.6.3`), dịch vụ `orders` hỗ trợ cả `rabbitmq` và `sqs` thông qua cấu hình `RETAIL_ORDERS_MESSAGING_PROVIDER`. Khi thiết kế hạ tầng 2 AZ (`ap-southeast-1a`, `ap-southeast-1b`), nhóm lựa chọn **Amazon SQS kết hợp Dead-Letter Queue (DLQ, `maxReceiveCount = 3`)** thay vì Amazon MQ for RabbitMQ vì các lý do kỹ thuật sau:

1. **Bài toán Quorum trên 2 AZ:** Amazon MQ for RabbitMQ không cung cấp chế độ Active/Standby 2-AZ (khác với ActiveMQ), mà chỉ hỗ trợ Single-instance (1 AZ, không HA) hoặc Cluster 3 broker. Nếu ép triển khai cụm 3 broker vào 2 AZ (phân bổ 2 broker ở AZ-A và 1 broker ở AZ-B), khi AZ-A gặp sự cố sẽ mất 2/3 node, dẫn đến mất quorum và gián đoạn hoàn toàn hàng đợi.
2. **Độ sẵn sàng mặc định Multi-AZ của SQS:** Amazon SQS là dịch vụ serverless được AWS phân tán dữ liệu trên nhiều AZ trong region theo mặc định, không cần quản lý broker, không có điểm nghẽn quorum khi 1 AZ mất kết nối.
3. **Bảo mật & Chi phí:** SQS hỗ trợ mã hóa SSE-KMS, truy cập không cần static credential thông qua EKS Pod Identity, và tính phí theo lượng thông điệp thực tế (tiết kiệm đáng kể so với 3 broker EC2 chạy 24/7).

---

## 4. Thiết kế chi tiết từng tầng

### 4.1. Tầng Mạng (`iac/01-network`)
- **Không gian địa chỉ:** VPC `10.0.0.0/16` phân bổ 6 subnet trên 2 AZ, giữ nguyên dải `10.0.128.0/17` cho mở rộng tương lai:
  - Public Subnets (`/20`): `10.0.0.0/20`, `10.0.16.0/20` (gắn tag `kubernetes.io/role/elb=1`).
  - Private App Subnets (`/19`): `10.0.32.0/19`, `10.0.64.0/19` (gắn tag `kubernetes.io/role/internal-elb=1` và `karpenter.sh/discovery`).
  - Isolated Data Subnets (`/20`): `10.0.96.0/20`, `10.0.112.0/20` (bảng định tuyến chỉ chứa tuyến `local`, hoàn toàn tách biệt khỏi Internet).
- **NAT Gateway:** Hỗ trợ biến `single_nat_gateway` (`true` ở `dev` để tiết kiệm chi phí, `false` ở `prod` để mỗi AZ có 1 NAT Gateway và 1 route table riêng, loại bỏ Single Point of Failure).
- **VPC Endpoints & Giám sát:** Bật sẵn Gateway Endpoints miễn phí cho S3 và DynamoDB; Interface Endpoints (`ecr.api`, `ecr.dkr`, `sts`, `secretsmanager`, `sqs`) bật qua biến `enable_interface_endpoints`. VPC Flow Logs ghi về CloudWatch Logs (14 ngày ở `dev`, 30 ngày ở `prod`).

### 4.2. Tầng Bảo mật & Biên (`iac/02-security-edge`)
- **Mã hóa KMS:** Tách 2 khóa KMS có xoay vòng tự động (`enable_key_rotation = true`): khóa `eks` cho envelope encryption Kubernetes Secrets và khóa `data` cho RDS, Valkey, DynamoDB, SQS, S3, ECR, Secrets Manager.
- **AWS WAFv2:** Triển khai WebACL phạm vi `REGIONAL` gồm `AWSManagedRulesCommonRuleSet`, `AWSManagedRulesKnownBadInputsRuleSet` và rule giới hạn tốc độ (`RateLimitPerIP`, mặc định 2000 req/5 phút/IP).
- **ACM & Route 53 (Tùy chọn):** Điều khiển qua biến `domain_name` và `route53_zone_name`. Khi để trống (chế độ lab), ALB chạy HTTP cổng 80 để kiểm thử; khi gắn tên miền thật, cấu hình tự động cấp chứng chỉ ACM xác thực DNS và bật HTTPS TLS 1.3 (`ELBSecurityPolicy-TLS13-1-2-2021-06`) kèm chuyển hướng 443.

### 4.3. Tầng Dữ liệu & Nhắn tin (`iac/03-data`)
- **RDS MySQL 8.0 (`catalog`) & RDS PostgreSQL 16 (`orders`):** Đặt tại Isolated Data Subnets, lưu trữ `gp3` mã hóa KMS, sao lưu tự động 7 ngày. Security Group chỉ mở cổng `3306` và `5432` từ dải Private App Subnets (`10.0.32.0/19`, `10.0.64.0/19`). Bật `multi_az = true` và `deletion_protection = true` ở `prod`.
- **ElastiCache for Valkey 7.2 (`checkout`):** Bật mã hóa đường truyền (`transit_encryption_enabled = true`), mã hóa lưu trữ KMS và `auth_token` sinh ngẫu nhiên 32 ký tự lưu tại Secrets Manager. Ở `prod` chạy 2 node Multi-AZ (`automatic_failover_enabled = true`).
- **DynamoDB (`carts`):** Chế độ `PAY_PER_REQUEST`, bật Point-in-Time Recovery (PITR) và mã hóa KMS, kèm chỉ mục `idx_global_customerId` theo đúng schema `v1.6.3`.

### 4.4. Tầng Compute & EKS (`iac/04-eks`)
- **Amazon EKS `1.36`:** Cấu hình `authentication_mode = "API"` (dùng **EKS Access Entries**, loại bỏ `aws-auth` ConfigMap), bật đủ 5 loại Control Plane Logs (`api`, `audit`, `authenticator`, `controllerManager`, `scheduler`) và mã hóa KMS cho Kubernetes Secrets. *(Lưu ý: cần kiểm tra phiên bản Standard Support thực tế tại `ap-southeast-1` bằng `aws eks describe-cluster-versions` trước khi chạy `terraform apply`.)*
- **Core Add-ons:** `vpc-cni` (bật `ENABLE_PREFIX_DELEGATION = "true"` và `enableNetworkPolicy = "true"`), `coredns` (2 replicas phân tán 2 AZ), `kube-proxy`, `aws-ebs-csi-driver` (`gp3` làm StorageClass mặc định ở layer 05), `eks-pod-identity-agent`.
- **EKS Pod Identity:** Ánh xạ IAM Role trực tiếp cho 7 ServiceAccount (`ebs-csi-controller-sa`, `carts`, `orders`, `external-secrets`, `aws-load-balancer-controller`, `karpenter`, `loki`).
- **Node Groups:** System Managed Node Group gồm 2 node On-Demand trải đều 2 AZ với taint `CriticalAddonsOnly=true:NoSchedule` để cô lập add-on hệ thống; workload ứng dụng chạy trên node do Karpenter cấp phát (`EC2NodeClass` AL2023, `NodePool` ưu tiên ARM64 Graviton `c7g`/`m7g`/`t4g` kết hợp Spot và On-Demand).

### 4.5. Tầng GitOps, Bảo mật Workload & Observability (`iac/05-platform-addons` & `gitops/`)
- **ArgoCD App-of-Apps:** Layer `05-platform-addons` cài đặt ArgoCD (chạy trên System Node Group) và tạo Root Application `platform-bootstrap` trỏ về `gitops/bootstrap`, đồng bộ theo thứ tự `sync-wave` (`1`: LBC, ESO, Karpenter → `2`: Infrastructure configs & Observability → `3`: Ứng dụng `retail-store`).
- **Bảo mật & Chống chịu trên Namespace `retail-store`:**
  - Gắn nhãn Pod Security Admission `pod-security.kubernetes.io/enforce: restricted` (`runAsNonRoot`, `readOnlyRootFilesystem: true`, `allowPrivilegeEscalation: false`, `capabilities.drop: ["ALL"]`, `seccompProfile: RuntimeDefault`).
  - Mỗi microservice đều có `HPA` (`minReplicas: 2`, `maxReplicas: 6`, ngưỡng CPU 70%), `PDB` (`minAvailable: 1`), `topologySpreadConstraints` theo `topology.kubernetes.io/zone` (`maxSkew: 1`, `whenUnsatisfiable: ScheduleAnyway` để đảm bảo phân tán đều 2 AZ nhưng không kẹt lịch khi 1 AZ bị drain), `startupProbe`/`readinessProbe`/`livenessProbe`, và `NetworkPolicy` theo mô hình `default-deny-all` kết hợp allowlist tối thiểu.
- **Observability & CI/CD:** Cấu hình `kube-prometheus-stack` (Prometheus + Grafana lưu trên EBS `gp3`), `Loki` lưu trữ S3 qua Pod Identity, `OpenTelemetry Collector`, và GitHub Actions (`.github/workflows/ci.yml`) tích hợp AWS IAM OIDC (không dùng static AWS access key).
- **AIOps Guardian (Tùy chọn):** Đặt tại `gitops/optional/aiops-guardian/`, không kích hoạt mặc định trong `gitops/bootstrap/kustomization.yaml`, lấy API key Gemini và Telegram token qua `ExternalSecret`.

---

## 5. Bảng kiểm chuẩn trạng thái thực tế

Toàn bộ kết quả kiểm tra tĩnh dưới đây được trích xuất trực tiếp từ file log thực tế tại [`docs/evidence/static-validation.log`](docs/evidence/static-validation.log):

| Thành phần | Đã kiểm tra tĩnh | Đã deploy AWS | Đã verify runtime | Bằng chứng |
| :--- | :--- | :--- | :--- | :--- |
| `iac/00-bootstrap` | Đạt (`fmt` + `validate`) | Chưa (`chưa chạy apply`) | Chưa | `docs/evidence/static-validation.log` |
| `iac/01-network` | Đạt (`fmt` + `validate`) | Chưa (`chưa chạy apply`) | Chưa | `docs/evidence/static-validation.log` |
| `iac/02-security-edge` | Đạt (`fmt` + `validate`) | Chưa (`chưa chạy apply`) | Chưa | `docs/evidence/static-validation.log` |
| `iac/03-data` | Đạt (`fmt` + `validate`) | Chưa (`chưa chạy apply`) | Chưa | `docs/evidence/static-validation.log` |
| `iac/04-eks` | Đạt (`fmt` + `validate`) | Chưa (`chưa chạy apply`) | Chưa | `docs/evidence/static-validation.log` |
| `iac/05-platform-addons` | Đạt (`fmt` + `validate`) | Chưa (`chưa chạy apply`) | Chưa | `docs/evidence/static-validation.log` |
| `gitops/bootstrap` | Đạt (`kubectl kustomize`: 219 dòng) | Chưa | Chưa | `docs/evidence/static-validation.log` |
| `gitops/infrastructure` | Đạt (`kubectl kustomize`: 87 dòng) | Chưa | Chưa | `docs/evidence/static-validation.log` |
| `gitops/apps/retail-store` | Đạt (`kubectl kustomize`: 1051 dòng) | Chưa | Chưa | `docs/evidence/static-validation.log` |
| `gitops/optional/aiops-guardian` | Đạt (`kubectl kustomize`: 88 dòng) | Chưa (mặc định tắt) | Chưa | `docs/evidence/static-validation.log` |
| `scripts/*.sh` (4 script) | Đạt (`bash -n` toàn bộ) | Không áp dụng | Chưa (chờ cluster thật) | `scripts/00-preflight-check.sh` |
| `kubeconform` & `trivy` | Bỏ qua (chưa cài trên máy) | Không áp dụng | Không áp dụng | `docs/evidence/static-validation.log` |

---

## 6. Kịch bản kiểm thử HA & Bảo mật (sau khi deploy)

Sau khi triển khai hạ tầng lên AWS và đồng bộ ArgoCD, thực thi bộ kiểm thử tự động:

```bash
export ENV=prod
export AWS_REGION=ap-southeast-1
export ALB_URL="http://$(kubectl get ingress retail-store-ui -n retail-store -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')"
./scripts/02-ha-test-suite.sh
```

Khung ghi nhận số đo thực tế khi nghiệm thu:

| Kịch bản kiểm thử | Mục tiêu kỳ vọng | Kết quả đo thực tế (RTO / HTTP / Trạng thái) |
| :--- | :--- | :--- |
| 1. Pod Security Admission (`restricted`) | Pod `privileged: true` bị từ chối tạo mới | *[Điền sau khi chạy `02-ha-test-suite.sh`]* |
| 2. Drain toàn bộ node tại `ap-southeast-1a` | Pod tự động chuyển sang `ap-southeast-1b` / Karpenter cấp node mới, dịch vụ không gián đoạn | *[Điền thời gian phục hồi (giây) & tỷ lệ HTTP 200]* |
| 3. RDS Multi-AZ Failover (`catalog` & `orders`) | Chuyển sang standby ở AZ còn lại và tự phục hồi kết nối | *[Điền thời gian RTO & trạng thái DB]* |
| 4. ElastiCache Valkey Failover (`checkout`) | Tự động bầu Primary mới (`automatic_failover_enabled = true`) | *[Điền thời gian failover & trạng thái kết nối]* |
| 5. AWS WAFv2 SQLi / XSS Probe | Trả về mã HTTP `403 Forbidden` | *[Điền mã HTTP trả về thực tế]* |

---

## 7. Ước tính chi phí (`dev` vs `prod`) và Teardown an toàn

### 7.1. Bảng ước tính chi phí tham khảo tại `ap-southeast-1`

> *Lưu ý: Các con số dưới đây là ước tính tham khảo theo bảng giá công bố khu vực Singapore (`ap-southeast-1`) cho 1 tháng chạy liên tục (730 giờ), chưa bao gồm lưu lượng truyền tải dữ liệu ra ngoài (Data Transfer Out) biến động theo tải thực tế.*

| Thành phần | Chế độ `dev.tfvars` (Tiết kiệm) | Ước tính `dev` (/tháng) | Chế độ `prod.tfvars` (2-AZ HA) | Ước tính `prod` (/tháng) |
| :--- | :--- | :--- | :--- | :--- |
| EKS Control Plane | 1 cluster | ~\$73 | 1 cluster | ~\$73 |
| NAT Gateway | 1 NAT GW | ~\$43 | 2 NAT GW (2 AZ) | ~\$86 |
| VPC Interface Endpoints | Tắt (`false`) | \$0 | 5 endpoints x 2 AZ | ~\$73 |
| System Node Group | 2 x `t3.medium` On-Demand | ~\$68 | 2 x `t3.medium` On-Demand | ~\$68 |
| App Compute (Karpenter) | 1–2 x `t4g.medium` Spot | ~\$15–\$25 | 2–4 x `c7g`/`m7g` Spot/OD | ~\$60–\$120 |
| RDS MySQL + PostgreSQL | 2 x `db.t4g.micro` Single-AZ | ~\$28 | 2 x `db.t4g.small` Multi-AZ | ~\$110 |
| ElastiCache Valkey | 1 x `cache.t4g.micro` | ~\$13 | 2 x `cache.t4g.small` Multi-AZ | ~\$52 |
| ALB + WAFv2 + S3 + SQS + DynamoDB | Lưu lượng lab thấp | ~\$25–\$35 | Lưu lượng chuẩn | ~\$35–\$55 |
| **Tổng ước tính** | | **~\$265 – \$285 / tháng** | | **~\$557 – \$637 / tháng** |

*(Khuyến nghị: khi thử nghiệm đồ án, triển khai `dev.tfvars` theo phiên và chạy teardown ngay sau khi thu thập xong kết quả kiểm thử để tối ưu chi phí theo giờ.)*

### 7.2. Hướng dẫn hủy hạ tầng an toàn (Teardown)

Để tránh lỗi kẹt Security Group / ENI do ALB hoặc node Karpenter chưa được giải phóng trước khi Terraform xóa VPC, luôn sử dụng script `scripts/99-safe-destroy.sh` theo đúng thứ tự:

1. Xóa `Ingress` trong namespace `retail-store` và chờ AWS Load Balancer Controller gỡ ALB.
2. Xóa `NodePool` và `EC2NodeClass` của Karpenter để thu hồi toàn bộ EC2 worker node.
3. Chạy `terraform destroy` ngược từ `05-platform-addons` → `04-eks` → `03-data` → `02-security-edge` → `01-network`.

---

## 8. Nhật ký lỗi đã gặp và cách xử lý trong quá trình rebuild

| STT | Vấn đề phát hiện | Cách xử lý đã thực hiện |
| :--- | :--- | :--- |
| 1 | `scripts/00-preflight-check.sh` phát hiện file `.env` từ bản cũ đang bị theo dõi trong Git index | Chạy `git rm --cached .env` để gỡ khỏi Git index mà vẫn giữ nguyên file trên đĩa, đồng thời bổ sung `.env*`, `*.tfstate*`, `*.pem`, `*.key` vào `.gitignore`. |
| 2 | Cần xác minh chính xác biến môi trường và schema của `retail-store-sample-app` (`v1.6.3`) | Clone trực tiếp tag `v1.6.3` từ repo gốc; xác nhận `carts` DynamoDB yêu cầu thêm GSI `idx_global_customerId`, `catalog` dùng `RETAIL_CATALOG_PERSISTENCE_USER` trong khi `orders` dùng `RETAIL_ORDERS_PERSISTENCE_USERNAME`, và `orders` hỗ trợ `RETAIL_ORDERS_MESSAGING_PROVIDER=sqs`. |
| 3 | Chạy `terraform init` song song nhiều layer trên Windows gây tranh chấp thư mục `TF_PLUGIN_CACHE_DIR` | Khởi tạo tuần tự từng layer hoặc chỉ định `-plugin-dir` cục bộ khi validate tĩnh; toàn bộ 6 layer đã vượt qua `terraform validate` sạch lỗi. |
