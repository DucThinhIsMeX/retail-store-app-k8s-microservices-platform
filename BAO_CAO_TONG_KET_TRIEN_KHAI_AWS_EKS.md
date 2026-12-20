# BÁO CÁO TỔNG KẾT ĐỒ ÁN CHUYÊN NGÀNH

---

## Thông tin đề tài

| Hạng mục | Nội dung |
| :--- | :--- |
| **Học phần** | NT114.R11 - Đồ án chuyên ngành (HK1, Năm học 2026-2027) |
| **Đề tài** | Nghiên cứu và xây dựng nền tảng vận hành ứng dụng microservices trên Kubernetes *(Building a Platform for Deploying and Operating Microservices on Kubernetes)* |
| **Giảng viên hướng dẫn** | ThS. Văn Thiên Luân |
| **Sinh viên thực hiện** | Đào Đức Thịnh (`23521495` - Chủ nhiệm đề tài) |
| | Nguyễn Bá Thiện (`23521480`) |
| **Ứng dụng mẫu** | `aws-containers/retail-store-sample-app` (`v1.6.3`) |
| **Kho mã nguồn** | `https://github.com/DucThinhIsMeX/plane-k8s-microservices-platform` |
| **Cấu hình triển khai duy nhất (`prod.tfvars`)** | AWS (Pay-as-you-go), vùng `ap-southeast-1` (Singapore), 2 Availability Zones (`ap-southeast-1a`, `ap-southeast-1b`) |

---

## Tóm tắt đồ án (Tiếng Việt)

Đồ án thiết kế và triển khai một nền tảng vận hành ứng dụng microservices trên Amazon EKS theo chuẩn AWS Cloud-Native 2-AZ High Availability tại vùng `ap-southeast-1`, tách bạch hoàn toàn lớp tính toán phi trạng thái (stateless) bên trong Kubernetes khỏi các dịch vụ lưu trữ có trạng thái (stateful) do AWS quản lý. Toàn bộ hạ tầng được mã hóa bằng Terraform phân thành 6 tầng phụ thuộc tuyến tính (`00-bootstrap` đến `05-platform-addons`), sử dụng khóa trạng thái S3 gốc (`use_lockfile = true` trên Terraform `1.16.4`) và tham số hóa thống nhất qua cấu hình sản xuất duy nhất tại `iac/envs/prod.tfvars`.

Tầng ứng dụng vận hành 5 microservices đa ngôn ngữ từ `aws-containers/retail-store-sample-app` phiên bản `v1.6.3`, bàn giao qua ArgoCD App-of-Apps, thu thập log và chỉ số theo mô hình PLG (`kube-prometheus-stack` + `Loki` S3 + `Grafana Alloy`), bảo vệ biên bằng AWS WAFv2 cùng chứng chỉ ACM HTTPS TLS 1.3 (hỗ trợ DNS ngoài không tốn phí Route 53 Hosted Zone), mở rộng node bằng Karpenter (`1.15.5`, ưu tiên Graviton non-burstable từ `4 vCPU`) và xác thực dịch vụ AWS qua EKS Pod Identity. Toàn bộ 6 tầng Terraform, các manifest GitOps, Helm values PLG và 4 script vận hành đã vượt qua kiểm tra tĩnh (`terraform fmt/validate`, `kubectl kustomize`, `kubeconform -strict`, `helm template`, `trivy config` mức `HIGH,CRITICAL`, `bash -n`) tại `docs/evidence/static-validation-prod.log`; các chỉ số kiểm thử runtime trực tiếp trên vùng `ap-southeast-1` đang ở trạng thái chờ triển khai thực nghiệm (`[Chờ thực nghiệm]`).

## Abstract (English)

This capstone project designs and builds a single, unified two-Availability-Zone High Availability platform for running microservices on Amazon EKS in `ap-southeast-1`, separating stateless Kubernetes workloads from AWS-managed stateful persistence and messaging services. Infrastructure is codified across six modular Terraform layers (`00-bootstrap` through `05-platform-addons`) using native S3 state locking (`use_lockfile = true` in Terraform `1.16.4`) and driven by a unified production specification in `iac/envs/prod.tfvars`.

The workload layer runs the five polyglot microservices of `aws-containers/retail-store-sample-app` (`v1.6.3`) via ArgoCD App-of-Apps, integrates a full PLG observability stack (`kube-prometheus-stack`, S3-backed `Loki`, and `Grafana Alloy`), enforces edge protection with AWS WAFv2 and ACM HTTPS TLS 1.3 (supporting external DNS validation without Route 53 Hosted Zone fees), scales compute with Karpenter (`1.15.5`, non-burstable Graviton instances from `4 vCPU`), and authenticates AWS API calls strictly through EKS Pod Identity. All six Terraform layers, GitOps manifests, PLG Helm templates, and operational scripts passed full static and security validation (`docs/evidence/static-validation-prod.log`), while live AWS runtime verification in `ap-southeast-1` is tracked cleanly as awaiting live execution.

---

## Danh mục hình ảnh

- **Hình 1.1:** Phạm vi và luồng vận hành tổng quan của nền tảng
- **Hình 2.1:** Đối chiếu bài toán Quorum 2-AZ giữa Amazon MQ RabbitMQ và Amazon SQS + DLQ
- **Hình 3.1:** Kiến trúc tổng thể hạ tầng AWS Cloud-Native 2-AZ
- **Hình 3.2:** Kiến trúc chi tiết 5 microservices `retail-store-sample-app` (`v1.6.3`) và ánh xạ AWS Managed Services
- **Hình 4.1:** Quy hoạch VPC `10.0.0.0/16`, bảng định tuyến và VPC Endpoints trên 2 AZ
- **Hình 4.2:** Mô hình phòng thủ nhiều lớp (Defense in Depth), luồng Secret và xác thực IAM
- **Hình 4.3:** Kết nối dữ liệu, mã hóa KMS và cơ chế Failover / DLQ tại tầng `03-data`
- **Hình 4.4:** Phân tách Node Group hệ thống, Karpenter / App Node Group và cơ chế HA cấp Pod
- **Hình 4.5:** Chuỗi phụ thuộc Terraform 6 tầng và thứ tự `sync-wave` trong ArgoCD App-of-Apps
- **Hình 4.6:** Quy trình kiểm tra tĩnh CI (`.github/workflows/ci.yml`) và vòng lặp đồng bộ GitOps
- **Hình 4.7:** Kiến trúc thu thập dữ liệu quan sát PLG (`Prometheus + Loki S3 + Grafana Alloy`)
- **Hình 5.1:** Kịch bản kiểm thử HA/Bảo mật và trình tự hủy hạ tầng an toàn

---

## Danh mục từ viết tắt

| Từ viết tắt | Diễn giải đầy đủ |
| :--- | :--- |
| **ACM** | AWS Certificate Manager |
| **ALB** | Application Load Balancer |
| **AZ** | Availability Zone (Vùng khả dụng) |
| **CI/CD** | Continuous Integration / Continuous Delivery (Tích hợp liên tục / Triển khai liên tục) |
| **CSI** | Container Storage Interface |
| **DLQ** | Dead-Letter Queue (Hàng đợi thông điệp lỗi) |
| **DSN** | Data Source Name (Chuỗi kết nối cơ sở dữ liệu) |
| **EBS** | Amazon Elastic Block Store |
| **ECR** | Amazon Elastic Container Registry |
| **EKS** | Amazon Elastic Kubernetes Service |
| **ENI** | Elastic Network Interface |
| **ESO** | External Secrets Operator |
| **GSI** | Global Secondary Index (Chỉ mục thứ cấp toàn cục trên DynamoDB) |
| **HA** | High Availability (Tính sẵn sàng cao) |
| **HPA** | Horizontal Pod Autoscaler |
| **IaC** | Infrastructure as Code (Hạ tầng dưới dạng mã) |
| **IMDSv2** | Instance Metadata Service Version 2 |
| **KMS** | AWS Key Management Service |
| **LBC** | AWS Load Balancer Controller |
| **LFI** | Local File Inclusion |
| **NAT** | Network Address Translation |
| **OIDC** | OpenID Connect |
| **OTLP** | OpenTelemetry Protocol |
| **PDB** | PodDisruptionBudget |
| **PITR** | Point-in-Time Recovery |
| **PSS** | Pod Security Standards |
| **RDS** | Amazon Relational Database Service |
| **RTO** | Recovery Time Objective (Mục tiêu thời gian khôi phục) |
| **SA** | Kubernetes ServiceAccount |
| **SG** | Security Group |
| **SQS** | Amazon Simple Queue Service |
| **SQLi** | SQL Injection |
| **VPC** | Amazon Virtual Private Cloud |
| **WAF** | Web Application Firewall |
| **XSS** | Cross-Site Scripting |

---

## Chương 1: Tổng quan đề tài

### 1.1. Đặt vấn đề
Khi xây dựng một nền tảng vận hành ứng dụng microservices trên Kubernetes từ đầu, kỹ sư hệ thống thường đối mặt với bốn bài toán cốt lõi: (1) cấu trúc hạ tầng dưới dạng mã sao cho tách biệt bán kính ảnh hưởng giữa tầng mạng, tầng dữ liệu và tầng tính toán; (2) tách toàn bộ dữ liệu bền vững khỏi vòng đời của container để tránh rủi ro mất dữ liệu hoặc kẹt gắn ổ đĩa liên vùng khi mở rộng cụm; (3) thiết lập lớp phòng thủ nhiều tầng từ biên mạng vào đến từng tiến trình; và (4) tự động hóa kiểm tra tĩnh lẫn đồng bộ cấu hình liên tục. Đồ án giải quyết trực tiếp bốn bài toán này thông qua mô hình Terraform 6 tầng độc lập, sử dụng hoàn toàn AWS Managed Services cho dữ liệu và vận hành ứng dụng trên Amazon EKS thông qua GitOps ArgoCD.

### 1.2. Mục tiêu đề tài
Đề tài tập trung giải quyết bốn mục tiêu kỹ thuật có thể kiểm chứng bằng mã nguồn và thực nghiệm:
1. Chuẩn hóa quy trình cấp phát hạ tầng AWS 2-AZ Production bằng Terraform phân tầng (`iac/envs/prod.tfvars`), có cơ chế khóa state S3 gốc.
2. Đóng gói và vận hành 5 microservices của `retail-store-sample-app` (`v1.6.3`) hoàn toàn phi trạng thái trên Amazon EKS, giao tiếp tới RDS MySQL, RDS PostgreSQL, ElastiCache Valkey, DynamoDB và SQS qua cơ chế quản lý bí mật tập trung và EKS Pod Identity.
3. Thiết lập phòng thủ nhiều lớp từ biên mạng (HTTPS TLS 1.3 ACM, AWS WAFv2, ALB) vào tới từng pod (`NetworkPolicy` khóa chặt IMDS, `Pod Security Standards` mức `restricted`, KMS encryption).
4. Thiết lập luồng CI kiểm tra tĩnh (`terraform validate`, `kubeconform`, `trivy`) và GitOps CD (ArgoCD App-of-Apps + PLG Observability), kèm kịch bản kiểm thử chịu lỗi Multi-AZ, bảo mật và dọn dẹp hạ tầng an toàn.

### 1.3. Phạm vi, đối tượng và kiến trúc Production chuẩn
Trọng tâm của đồ án là **nền tảng CI/CD, IaC và vận hành Kubernetes**, không phát triển lại mã nguồn nghiệp vụ của 5 microservices (sử dụng image đa kiến trúc chính thức `v1.6.3` từ AWS Containers). Toàn bộ mã nguồn được chuẩn hóa về **một cấu hình Production duy nhất** (`iac/envs/prod.tfvars`, vùng `ap-southeast-1` Singapore với 2 AZ `ap-southeast-1a` và `ap-southeast-1b`) nhằm bảo đảm độ trễ mạng thấp về Việt Nam và tính chịu lỗi 2-AZ đồng nhất:
- **Mạng & Biên bảo mật:** 2 NAT Gateway độc lập trên 2 AZ, 5 VPC Interface Endpoints (`ecr.api`, `ecr.dkr`, `sts`, `secretsmanager`, `sqs`), 2 Gateway Endpoints (`s3`, `dynamodb`), 5 Private ECR repositories (scan on push), AWS WAFv2 và chứng chỉ ACM HTTPS TLS 1.3 hỗ trợ DNS ngoài (ClouDNS) hoặc Route 53.
- **Dữ liệu & Tính toán:** RDS MySQL `8.0` và PostgreSQL `16` Multi-AZ (`db.t4g.small`), ElastiCache Valkey `7.2` Multi-AZ 2 node có `automatic_failover`, EKS `1.36` với System Managed Node Group (`2 × t3.medium`) và Karpenter `1.15.5` (ưu tiên ARM64 Graviton từ `4 vCPU` trở lên), xác thực bằng EKS Pod Identity.

```mermaid
flowchart LR
    classDef box fill:#f8f9fa,stroke:#333333,color:#111111;
    classDef opt fill:#ffffff,stroke:#666666,stroke-dasharray: 5 5,color:#111111;

    U["Người dùng / Client<br/>HTTP/HTTPS"] --> E["Lớp Edge & Mạng AWS<br/>WAFv2 -> ALB -> VPC 2-AZ"]
    E --> K["Nền tảng EKS & GitOps<br/>ArgoCD App-of-Apps<br/>LBC, ESO, Metrics Server"]
    K --> A["5 Microservices v1.6.3<br/>ui, catalog, carts, checkout, orders<br/>PSS restricted + NetworkPolicy"]
    A --> D["AWS Managed Services<br/>RDS MySQL/PG, Valkey,<br/>DynamoDB, SQS + DLQ"]
    K -.-> O["Observability & Kiểm thử<br/>kube-prometheus-stack<br/>02-ha-test-suite.sh"]

    class U,E,K,A,D box;
    class O opt;
```

**Hình 1.1:** Phạm vi và luồng vận hành tổng quan của nền tảng. Lưu lượng người dùng đi qua lớp bảo vệ biên AWS WAFv2 và ALB để vào cụm EKS đặt tại Private App Subnets, nơi ArgoCD điều phối các thành phần nền tảng và 5 microservices. Toàn bộ dữ liệu nghiệp vụ được đẩy ra tầng AWS Managed Services nằm ở Isolated Data Subnets hoặc truy cập qua VPC Gateway Endpoint, tách biệt khỏi vòng đời pod.

---

## Chương 2: Cơ sở lý thuyết và lựa chọn công nghệ

Thay vì liệt kê khái niệm lý thuyết thuần túy, bảng dưới đây tổng hợp các quyết định kỹ thuật trọng tâm của nền tảng, đối chiếu trực tiếp với những phương án thay thế phổ biến trong ngành để làm rõ cơ sở lựa chọn và sự đánh đổi.

| Nhóm bài toán | Phương án lựa chọn | Phương án thay thế | Lý do lựa chọn cho đồ án |
| :--- | :--- | :--- | :--- |
| **Lưu trữ dữ liệu ứng dụng** | **AWS Managed Services** (RDS MySQL, RDS PG, Valkey, DynamoDB, SQS) | Tự vận hành StatefulSet MySQL, PostgreSQL, Redis, RabbitMQ trong cụm K8s | Giảm rủi ro mất dữ liệu khi thay thế node, tận dụng sao lưu tự động 7 ngày, PITR, mã hóa KMS và Multi-AZ failover do AWS quản lý. |
| **Hàng đợi thông điệp (`orders`)** | **Amazon SQS + DLQ** (`maxReceiveCount = 3`) | Amazon MQ for RabbitMQ | Trên kiến trúc 2 AZ, cụm RabbitMQ 3 broker không đạt cân bằng quorum khi mất 1 AZ; SQS mặc định Multi-AZ, serverless và được `orders` `v1.6.3` hỗ trợ gốc (`SqsMessagingConfig.java`). |
| **Cân bằng tải & WAF** | **AWS ALB** (`target-type: ip`) + **AWS WAFv2** | NLB + NGINX Ingress + cert-manager | Giảm một lớp proxy trung gian trong cụm, đẩy thẳng lưu lượng tới Pod IP và gắn quy tắc WAFv2 trực tiếp ở lớp biên AWS. |
| **Mở rộng nút tính toán** | **Karpenter `1.15.5`** (`NodePool` `>= 4 vCPU`) | Cluster Autoscaler | Karpenter hợp nhất node trực tiếp qua EC2 Fleet, hỗ trợ đa kiến trúc ARM64 Graviton dòng non-burstable (`m7g.xlarge`, `c7g.xlarge`, `r7g.xlarge`), kết hợp On-Demand + Spot và SQS interruption queue, pin AMI ID trong `EC2NodeClass`. |
| **Danh tính Pod & Secret** | **EKS Pod Identity** (`pods.eks.amazonaws.com`) + **ESO** | Cấu hình `aws-auth` ConfigMap, IRSA thủ công hoặc lưu secret tĩnh | EKS Access Entries (`API`) và Pod Identity bỏ phụ thuộc OIDC thumbprint và không mở IMDS cho pod (`HttpPutResponseHopLimit = 1`); ESO đồng bộ thông tin DB/Valkey từ AWS Secrets Manager. |
| **Quản trị IaC & CD** | **Terraform 6 tầng** (`use_lockfile = true`) + **ArgoCD App-of-Apps** | Monolithic Terraform + chạy `kubectl apply` thủ công | Cô lập bán kính ảnh hưởng khi chỉnh sửa từng tầng (mạng tách khỏi dữ liệu và EKS); Terraform `>= 1.10` dùng khóa S3 gốc nên bỏ được bảng DynamoDB lock table; ArgoCD tự phát hiện và hoàn nguyên drift. |

### Phân tích bài toán Quorum 2-AZ cho tầng nhắn tin (`orders`)
Trong thực tế triển khai hai Availability Zones (`AZ-a` và `AZ-b`), Amazon MQ for RabbitMQ chỉ cung cấp hai mô hình là Single-instance (1 broker tại 1 AZ, không chịu lỗi AZ) hoặc Cluster 3 broker (yêu cầu tối thiểu 2/3 broker hoạt động để duy trì quorum). Khi chỉ có 2 AZ, bắt buộc phải đặt 2 broker tại một AZ và 1 broker tại AZ còn lại. Nếu `AZ-a` gặp sự cố, cụm mất 2/3 broker và ngưng xử lý thông điệp dù `AZ-b` vẫn hoạt động.

```mermaid
flowchart TB
    classDef good fill:#f8f9fa,stroke:#333333,color:#111111;
    classDef bad fill:#ffffff,stroke:#333333,stroke-dasharray: 5 5,color:#111111;

    subgraph MQ["Phương án loại bỏ: Amazon MQ RabbitMQ 3-node trên 2 AZ"]
        direction TB
        subgraph MQA["AZ-a (Sự cố mất điện/mạng)"]
            B1["Broker 1 (Mất)"]
            B2["Broker 2 (Mất)"]
        end
        subgraph MQB["AZ-b (Còn sống)"]
            B3["Broker 3 (1/3 node)"]
        end
        B3 --> QFAIL["Mất Quorum (cần 2/3)<br/>Hàng đợi ngưng hoạt động"]
    end

    subgraph SQS["Phương án chọn: Amazon SQS + DLQ (Serverless Multi-AZ)"]
        direction TB
        OP["orders Pod (ap-southeast-1a / 1b)<br/>RETAIL_ORDERS_MESSAGING_PROVIDER=sqs"] -->|HTTPS + KMS SSE| SQSM["Amazon SQS Queue<br/>retail-store-prod-orders-queue<br/>Sao lưu đa AZ tự động"]
        SQSM -->|"Lỗi xử lý > maxReceiveCount=3"| DLQ["Amazon SQS DLQ<br/>retail-store-prod-orders-dlq<br/>Lưu giữ 14 ngày"]
    end

    class B1,B2,B3,QFAIL bad;
    class OP,SQSM,DLQ good;
```

**Hình 2.1:** Đối chiếu bài toán Quorum 2-AZ giữa Amazon MQ RabbitMQ và Amazon SQS + DLQ. Việc chuyển sang Amazon SQS loại bỏ hoàn toàn nguy cơ mất quorum ở mô hình 2-AZ, đồng thời giảm chi phí vận hành 3 EC2 broker thường trực và tận dụng hỗ trợ gốc `SqsMessagingConfig` của dịch vụ `orders` phiên bản `v1.6.3`.

---

## Chương 3: Kiến trúc tổng thể và thiết kế ứng dụng microservices

### 3.1. Kiến trúc tổng thể hạ tầng AWS Cloud-Native (2 AZ)

Toàn bộ hạ tầng mạng và dịch vụ được triển khai đối xứng trên 2 Availability Zones tại Singapore (`ap-southeast-1a` và `ap-southeast-1b`) theo tệp cấu hình duy nhất `iac/envs/prod.tfvars`. Lưu lượng bên ngoài chỉ được phép đi qua AWS WAFv2 và ALB đặt tại Public Subnets với giao thức HTTPS TLS 1.3, trong khi toàn bộ nút tính toán EKS nằm ở Private App Subnets và các cơ sở dữ liệu quan hệ/bộ nhớ đệm nằm cô lập hoàn toàn trong Isolated Data Subnets không có đường ra Internet.

```mermaid
flowchart TB
    classDef solid fill:#f8f9fa,stroke:#333333,color:#111111;

    Client["Người dùng / Client"] --> DNS["DNS ngoài (ClouDNS) hoặc Route 53<br/>+ ACM Certificate TLS 1.3"]
    DNS --> WAF["AWS WAFv2 WebACL (REGIONAL)<br/>Common + KnownBadInputs + SQLi + RateLimit 2000"]
    WAF --> ALB["Application Load Balancer<br/>internet-facing, target-type: ip<br/>HTTPS :443 (TLS 1.3) & HTTP :80 -> 443"]

    subgraph AWSM["AWS-Managed VPC (Control Plane)"]
        EKS_CP["Amazon EKS Control Plane v1.36<br/>API Server + Access Entries (API) + KMS Secrets"]
    end

    subgraph VPC["Customer VPC 10.0.0.0/16 (2 AZ ap-southeast-1) | Dự phòng: 10.0.128.0/17"]
        subgraph Pub["Public Subnets: 10.0.0.0/20 (AZ-a) | 10.0.16.0/20 (AZ-b)"]
            ALB
            NAT1["NAT Gateway AZ-a + EIP"]
            NAT2["NAT Gateway AZ-b + EIP"]
        end

        subgraph Priv["Private App Subnets: 10.0.32.0/19 (AZ-a) | 10.0.64.0/19 (AZ-b)"]
            ENI["Cross-Account EKS ENIs<br/>kubelet :10250 & Control Plane traffic"]
            EKS_SYS["System Managed Node Group (2x t3.medium, 1/AZ)<br/>Taint: CriticalAddonsOnly=true:NoSchedule<br/>Shared System Controllers: ArgoCD | LBC | ESO<br/>CoreDNS | Metrics Server | Karpenter | EBS CSI*"]
            EKS_KARP["Karpenter v1.15.5 App Nodes (m7g.xlarge, c7g.xlarge >= 4 vCPU)<br/>5 Microservices (0 PVC) + PLG Stack (Prometheus, Grafana, Loki, Alloy)"]
        end

        subgraph Data["Isolated Data Subnets: 10.0.96.0/20 (AZ-a) | 10.0.112.0/20 (AZ-b) | Route: local only"]
            MySQL["RDS MySQL 8.0 Multi-AZ (:3306)<br/>db.t4g.small Primary + Standby"]
            PG["RDS PostgreSQL 16 Multi-AZ (:5432)<br/>db.t4g.small Primary + Standby"]
            Valkey["ElastiCache Valkey 7.2 Multi-AZ (:6379 TLS)<br/>2 nodes cache.t4g.small + automatic failover"]
        end

        GW["VPC Gateway Endpoints (Miễn phí)<br/>S3 + DynamoDB"]
        IF["VPC Interface Endpoints (SG :443)<br/>ecr.api, ecr.dkr, sts, secretsmanager, sqs"]
    end

    subgraph Reg["AWS Regional Managed Services (ap-southeast-1)"]
        DDB["Amazon DynamoDB<br/>retail-store-prod-carts (PAY_PER_REQUEST + PITR)"]
        SQS["Amazon SQS + DLQ<br/>retail-store-prod-orders-queue (maxReceiveCount=3)"]
        S3L["Amazon S3 (Loki Logs Bucket)<br/>KMS SSE + lifecycle 30d"]
        ECR["5 Private ECR Repositories<br/>Scan on push + KMS"]
        SM["AWS Secrets Manager + KMS<br/>(eks-kms & data-kms)"]
        CW["CloudWatch Logs (Riêng biệt PLG)<br/>Chỉ thu VPC Flow Logs (30d) + 5 EKS Control Plane Logs (30d)"]
    end

    EKS_CP <-->|"Private ENI :10250 / :443"| ENI
    EKS_CP --> CW
    ALB --> EKS_KARP
    EKS_KARP -->|3306| MySQL
    EKS_KARP -->|5432| PG
    EKS_KARP -->|6379 TLS| Valkey
    EKS_KARP --> GW --> DDB
    EKS_KARP --> GW --> S3L
    EKS_KARP --> SQS
    EKS_KARP --> IF --> ECR
    EKS_SYS --> SM

    class Client,DNS,WAF,ALB,EKS_CP,ENI,NAT1,NAT2,EKS_SYS,EKS_KARP,MySQL,PG,Valkey,GW,IF,DDB,SQS,S3L,ECR,SM,CW solid;
```

**Hình 3.1:** Kiến trúc tổng thể hạ tầng Production AWS Cloud-Native 2-AZ (`ap-southeast-1`). EKS Control Plane nằm trong AWS-Managed VPC kết nối qua cross-account ENIs vào Data Plane trong VPC `10.0.0.0/16`, tách biệt CloudWatch Logs (Flow Logs + Control Plane Logs) với tầng PLG trong cụm. `*EBS CSI chỉ cấp PVC gp3 cho Prometheus (20Gi), Grafana (5Gi) và Loki TSDB (10Gi) — cả 5 microservices hoàn toàn phi trạng thái (0 PVC)`.

### 3.2. Kiến trúc chi tiết ứng dụng `retail-store-sample-app` (`v1.6.3`) và ánh xạ dữ liệu

Ứng dụng mẫu gồm 5 microservices độc lập triển khai trong cùng namespace `retail-store` (gắn nhãn Pod Security Admission `enforce: restricted`). Qua kiểm tra trực tiếp mã nguồn `v1.6.3` tại các tệp Helm `configmap.yml`, `deployment.yaml`, `values.yaml`, `repository.go` và `SqsMessagingConfig.java`, cấu hình biến môi trường, cổng kết nối và endpoint sức khỏe của từng dịch vụ được xác định chính xác như sau:

```mermaid
flowchart LR
    classDef svc fill:#f8f9fa,stroke:#333333,color:#111111;
    classDef aws fill:#ffffff,stroke:#333333,color:#111111;

    ALB["AWS ALB :80<br/>healthcheck: /actuator/health/readiness"] -->|HTTP :8080| UI

    subgraph NS["Kubernetes Namespace: retail-store (PSS: restricted | HPA 2..6 | PDB minAvailable: 1)"]
        UI["ui (Java / Spring Boot)<br/>retail-store-sample-ui:1.6.3<br/>Port: 8080 | /actuator/health/readiness"]
        Catalog["catalog (Go)<br/>retail-store-sample-catalog:1.6.3<br/>Port: 8080 | /health"]
        Carts["carts (Java 21 / Spring Boot 3.5.16)<br/>retail-store-sample-cart:1.6.3<br/>Port: 8080 | /actuator/health/readiness"]
        Checkout["checkout (Node.js / TypeScript)<br/>retail-store-sample-checkout:1.6.3<br/>Port: 8080 | /health"]
        Orders["orders (Java 21 / Spring Boot 3.5.16)<br/>retail-store-sample-orders:1.6.3<br/>Port: 8080 | /actuator/health/readiness"]

        UI -->|"RETAIL_UI_ENDPOINTS_CATALOG<br/>http://catalog:80"| Catalog
        UI -->|"RETAIL_UI_ENDPOINTS_CARTS<br/>http://carts:80"| Carts
        UI -->|"RETAIL_UI_ENDPOINTS_CHECKOUT<br/>http://checkout:80"| Checkout
        UI -->|"RETAIL_UI_ENDPOINTS_ORDERS<br/>http://orders:80"| Orders
        Checkout -->|"RETAIL_CHECKOUT_ENDPOINTS_ORDERS<br/>http://orders:80"| Orders
    end

    Catalog -->|"TCP :3306 (MySQL)<br/>RETAIL_CATALOG_PERSISTENCE_USER/PASSWORD"| RDS_M["RDS MySQL 8.0 Multi-AZ<br/>db: catalog"]
    Carts -->|"HTTPS :443 via Gateway VPCE<br/>RETAIL_CART_PERSISTENCE_DYNAMODB_TABLE_NAME"| DDB["Amazon DynamoDB<br/>retail-store-prod-carts<br/>GSI: idx_global_customerId"]
    Checkout -->|"TLS :6379<br/>RETAIL_CHECKOUT_PERSISTENCE_REDIS_URL<br/>rediss://:auth_token@host:6379"| Valkey["ElastiCache Valkey 7.2 Multi-AZ<br/>auth_token + KMS"]
    Orders -->|"TCP :5432 (PostgreSQL)<br/>RETAIL_ORDERS_PERSISTENCE_USERNAME/PASSWORD"| RDS_P["RDS PostgreSQL 16 Multi-AZ<br/>db: orders (Flyway V1)"]
    Orders -->|"HTTPS :443<br/>RETAIL_ORDERS_MESSAGING_PROVIDER=sqs<br/>RETAIL_ORDERS_MESSAGING_SQS_TOPIC"| SQS["Amazon SQS + DLQ<br/>retail-store-prod-orders-queue"]

    class UI,Catalog,Carts,Checkout,Orders svc;
    class ALB,RDS_M,DDB,Valkey,RDS_P,SQS aws;
```

**Hình 3.2:** Kiến trúc chi tiết 5 microservices `retail-store-sample-app` (`v1.6.3`) và ánh xạ AWS Managed Services. Luồng giao tiếp nội bộ chỉ mở qua `NetworkPolicy` từ `ui` tới bốn dịch vụ nghiệp vụ và từ `checkout` sang `orders`, trong khi năm luồng kết nối ra ngoài đều ánh xạ 1-1 hoặc 1-2 tới các dịch vụ được AWS quản lý.

#### Bảng ánh xạ chi tiết 5 microservices và biến môi trường xác minh từ `v1.6.3`

| Microservice | Ngôn ngữ & Image (`1.6.3`) | Cổng & Probe sức khỏe | Dịch vụ lưu trữ AWS | Biến môi trường & Khóa Secret chính |
| :--- | :--- | :--- | :--- | :--- |
| `ui` | Java (Spring Boot)<br/>`retail-store-sample-ui:1.6.3` | `8080`<br/>Readiness: `/actuator/health/readiness`<br/>Liveness: `/actuator/health/liveness` | Không có (Stateless Frontend / BFF) | `RETAIL_UI_ENDPOINTS_{CATALOG,CARTS,CHECKOUT,ORDERS}=http://<svc>:80`, `RETAIL_UI_SEARCH_ENABLED="false"` |
| `catalog` | Go<br/>`retail-store-sample-catalog:1.6.3` | `8080`<br/>Startup/Readiness/Liveness: `/health` | Amazon RDS for MySQL `8.0` (`gp3`, KMS) | `RETAIL_CATALOG_PERSISTENCE_PROVIDER=mysql`, `RETAIL_CATALOG_PERSISTENCE_USER` *(lưu ý khác `orders`)*, `RETAIL_CATALOG_PERSISTENCE_PASSWORD`, `RETAIL_CATALOG_PERSISTENCE_ENDPOINT` |
| `carts` | Java 21 (Spring Boot `3.5.16`)<br/>`retail-store-sample-cart:1.6.3` | `8080`<br/>Readiness: `/actuator/health/readiness`<br/>Liveness: `/actuator/health/liveness` | Amazon DynamoDB (`PAY_PER_REQUEST`, PITR, GSI `idx_global_customerId`) | `RETAIL_CART_PERSISTENCE_PROVIDER=dynamodb`, `RETAIL_CART_PERSISTENCE_DYNAMODB_TABLE_NAME=retail-store-prod-carts`, `RETAIL_CART_PERSISTENCE_DYNAMODB_CREATE_TABLE="false"`, `AWS_REGION=ap-southeast-1` |
| `checkout` | Node.js / TypeScript<br/>`retail-store-sample-checkout:1.6.3` | `8080`<br/>Startup/Readiness/Liveness: `/health` | Amazon ElastiCache for Valkey `7.2` (TLS + `auth_token`) | `RETAIL_CHECKOUT_PERSISTENCE_PROVIDER=redis`, `RETAIL_CHECKOUT_PERSISTENCE_REDIS_URL=rediss://:<auth_token>@<host>:6379`, `RETAIL_CHECKOUT_ENDPOINTS_ORDERS=http://orders:80` |
| `orders` | Java 21 (Spring Boot `3.5.16`)<br/>`retail-store-sample-orders:1.6.3` | `8080`<br/>Readiness: `/actuator/health/readiness`<br/>Liveness: `/actuator/health/liveness` | Amazon RDS for PostgreSQL `16` + Amazon SQS (+ DLQ) | `RETAIL_ORDERS_PERSISTENCE_PROVIDER=postgres`, `RETAIL_ORDERS_PERSISTENCE_USERNAME`, `RETAIL_ORDERS_PERSISTENCE_PASSWORD`, `RETAIL_ORDERS_MESSAGING_PROVIDER=sqs`, `RETAIL_ORDERS_MESSAGING_SQS_TOPIC=retail-store-prod-orders-queue`, `AWS_REGION=ap-southeast-1` |

Việc tách toàn bộ trạng thái bền vững ra khỏi cụm Kubernetes giải quyết ba vấn đề vận hành trực tiếp: (1) mọi Pod ứng dụng có thể bị tiêu hủy hoặc chuyển AZ trong quá trình scale-in/drain node mà không cần chờ tháo-gắn EBS PVC theo AZ (`ReadWriteOnce`), (2) loại bỏ nhu cầu cấu hình bộ nhớ đệm/sao chép dữ liệu thủ công cho MySQL và PostgreSQL, và (3) giảm tải CPU/RAM trên worker node để nhường tài nguyên cho quá trình mở rộng ngang qua HPA. Cần lưu ý chi tiết thực tế từ mã nguồn Go của `catalog` (`src/catalog/repository/repository.go`): chuỗi DSN được nối trực tiếp bằng `fmt.Sprintf` không qua URL-encoding, do đó mật khẩu MySQL trong `03-data` bắt buộc đặt `special = false` (24 ký tự chữ-số) để tránh lỗi xác thực `Error 1045`.

---

## Chương 4: Thiết kế và triển khai từng tầng nền tảng

### 4.1. Tầng Mạng (`iac/01-network`)

Tầng mạng tạo một VPC duy nhất (`10.0.0.0/16`) trải đều 2 AZ tại `ap-southeast-1`, phân chia 6 subnet theo 3 mức tiếp xúc mạng và dành sẵn nửa không gian địa chỉ (`10.0.128.0/17`) cho mở rộng sau này. Mỗi AZ có một NAT Gateway và route table riêng (`single_nat_gateway = false`), kết hợp đầy đủ 2 Gateway Endpoints (`S3`, `DynamoDB`) và 5 Interface Endpoints (`enable_interface_endpoints = true`).

```mermaid
flowchart TB
    classDef net fill:#f8f9fa,stroke:#333333,color:#111111;

    IGW["Internet Gateway<br/>retail-store-prod-igw"]

    subgraph VPC["VPC 10.0.0.0/16 (Dự phòng: 10.0.128.0/17)"]
        subgraph AZ1["Availability Zone A (ap-southeast-1a)"]
            PUB1["Public Subnet 10.0.0.0/20<br/>tag: kubernetes.io/role/elb=1"]
            NAT1["NAT Gateway 0 + EIP"]
            APP1["Private App Subnet 10.0.32.0/19<br/>tag: internal-elb=1, karpenter.sh/discovery"]
            DAT1["Isolated Data Subnet 10.0.96.0/20"]
        end
        subgraph AZ2["Availability Zone B (ap-southeast-1b)"]
            PUB2["Public Subnet 10.0.16.0/20<br/>tag: kubernetes.io/role/elb=1"]
            NAT2["NAT Gateway 1 + EIP"]
            APP2["Private App Subnet 10.0.64.0/19<br/>tag: internal-elb=1, karpenter.sh/discovery"]
            DAT2["Isolated Data Subnet 10.0.112.0/20"]
        end

        RTP["rt-public<br/>0.0.0.0/0 -> IGW"]
        RTA1["rt-private-app-0<br/>0.0.0.0/0 -> NAT 0"]
        RTA2["rt-private-app-1<br/>0.0.0.0/0 -> NAT 1"]
        RTD["rt-isolated-data<br/>Chỉ tuyến local (Không IGW / Không NAT)"]

        VPCE_GW["Gateway Endpoints (Miễn phí)<br/>com.amazonaws.ap-southeast-1.s3 & dynamodb"]
        VPCE_IF["Interface Endpoints (SG :443)<br/>ecr.api, ecr.dkr, sts, secretsmanager, sqs"]
    end

    CW["CloudWatch Logs<br/>/aws/vpc/retail-store-prod-flow-logs<br/>(Lưu trữ 30 ngày)"]

    PUB1 & PUB2 --- RTP --> IGW
    APP1 --- RTA1 --> NAT1 --> IGW
    APP2 --- RTA2 --> NAT2 --> IGW
    DAT1 & DAT2 --- RTD
    RTA1 & RTA2 & RTD --> VPCE_GW
    APP1 & APP2 --> VPCE_IF
    VPC -->|"Flow Log ALL"| CW

    class IGW,PUB1,PUB2,NAT1,NAT2,APP1,APP2,DAT1,DAT2,RTP,RTA1,RTA2,RTD,VPCE_GW,VPCE_IF,CW net;
```

**Hình 4.1:** Quy hoạch VPC `10.0.0.0/16`, bảng định tuyến và VPC Endpoints trên 2 AZ (`ap-southeast-1`). Nhờ tách riêng hai route table `rt-private-app-0` và `rt-private-app-1`, lưu lượng ra ngoài của mỗi AZ đi thẳng qua NAT Gateway đặt tại chính AZ đó, không phụ thuộc chéo AZ. Các Gateway Endpoint cho S3 và DynamoDB gắn trực tiếp vào route table nên không phát sinh phí xử lý theo giờ.

### 4.2. Tầng Bảo mật biên, KMS và Quản lý danh tính/Secret (`iac/02-security-edge`, ESO)

Tầng bảo mật áp dụng nguyên tắc phòng thủ theo chiều sâu từ ngoài biên vào tận tiến trình bên trong container, kết hợp mã hóa bằng hai khóa KMS xoay vòng tự động hằng năm (`eks` cho envelope encryption Kubernetes Secrets và `data` cho RDS, Valkey, DynamoDB, SQS, S3, Secrets Manager). Tại biên ALB, `iac/02-security-edge` tách biến `certificate_arn` và `create_route53_zone` (`false` mặc định khi dùng DNS ngoài như ClouDNS, hoặc `true` nếu muốn tạo Hosted Zone + validation tự động) để xuất `acm_validation_records` (Name/Type/Value CNAME) xác thực ACM DNS validation và giữ nguyên bản ghi phục vụ tự gia hạn; Ingress `ui` cấu hình chuyển hướng HTTP `:80` sang HTTPS `:443` với `ELBSecurityPolicy-TLS13-1-2-2021-06`, còn ArgoCD và Grafana giữ `ClusterIP` truy cập qua `kubectl port-forward`.

Ở lớp ứng dụng, thông tin kết nối DB/Valkey đồng bộ từ AWS Secrets Manager qua ESO, còn quyền gọi dịch vụ AWS sử dụng duy nhất **EKS Pod Identity** (`pods.eks.amazonaws.com` qua `169.254.170.23:80`). Tệp `06-network-policies.yaml` chặn toàn bộ kết nối mặc định (`default-deny-all`), gỡ bỏ hoàn toàn quyền egress tới `169.254.169.254:80` và kết hợp với `HttpPutResponseHopLimit = 1` trên EC2 Launch Template của cả System lẫn Karpenter node để khóa chặt truy cập Host IMDS từ bên trong pod.

```mermaid
flowchart LR
    classDef sec fill:#f8f9fa,stroke:#333333,color:#111111;

    subgraph Edge["1. Phòng thủ lưu lượng mạng (Defense in Depth)"]
        direction LR
        C["Client"] --> WAF["AWS WAFv2<br/>Common + KnownBadInputs<br/>+ SQLi + RateLimit 2000"]
        WAF --> ALB["ALB SG: HTTP :80 -> HTTPS :443<br/>TLS 1.3 (ACM DNS CNAME Validation)"]
        ALB --> NP["VPC CNI NetworkPolicy<br/>default-deny-all + Pod Identity :80<br/>+ PSS restricted (IMDS bị khóa hoàn toàn)"]
        NP --> DBSG["Data SGs (:3306, :5432, :6379)<br/>Chỉ mở từ Private App CIDRs"]
    end

    subgraph Secret["2. Luồng đồng bộ Secret (ESO)"]
        direction LR
        SM["AWS Secrets Manager<br/>(Mã hóa KMS data)"] --> ESO["External Secrets Operator<br/>ClusterSecretStore: aws-secrets-manager"]
        ESO -->|"Tạo K8s Secret<br/>(Envelope KMS eks)"| K8SSEC["catalog-db-secret<br/>orders-db-secret<br/>checkout-valkey-secret"]
        K8SSEC -->|"envFrom secretRef"| PODS["catalog, orders, checkout"]
    end

    subgraph IAM["3. Luồng EKS Pod Identity (carts, orders, loki, controllers)"]
        direction LR
        SA["ServiceAccount (carts, orders, loki)"] -->|"169.254.170.23:80<br/>AWS_CONTAINER_CREDENTIALS_FULL_URI"| PIA["EKS Pod Identity Agent<br/>pods.eks.amazonaws.com -> STS"]
    end

    class C,WAF,ALB,NP,DBSG,SM,ESO,K8SSEC,PODS,SA,PIA sec;
```

**Hình 4.2:** Mô hình phòng thủ nhiều lớp (Defense in Depth), HTTPS TLS 1.3 ACM, luồng Secret ESO và EKS Pod Identity. Đối với `checkout-valkey-secret`, `ExternalSecret` ghép chuỗi `rediss://:{{ .auth_token }}@{{ .host }}:{{ .port }}` trực tiếp trước khi nạp vào pod `checkout`. Toàn bộ pod ứng dụng bị chặn khỏi Host IMDS ở cả tầng mạng (`NetworkPolicy`) lẫn tầng EC2 (`HttpPutResponseHopLimit = 1`).

### 4.3. Tầng Dữ liệu và Nhắn tin (`iac/03-data`)

Tầng dữ liệu triển khai 5 thành phần lưu trữ tách biệt hoàn toàn theo từng microservice, đặt các cơ sở dữ liệu có cổng mạng riêng vào Isolated Data Subnets và sinh mật khẩu ngẫu nhiên 24–32 ký tự bằng `random_password` lưu tại Secrets Manager. Ở cấu hình `prod.tfvars`, RDS MySQL, RDS PostgreSQL và ElastiCache Valkey đều bật Multi-AZ kèm dự phòng tự động.

```mermaid
flowchart TB
    classDef data fill:#f8f9fa,stroke:#333333,color:#111111;
    classDef stby fill:#ffffff,stroke:#666666,stroke-dasharray: 5 5,color:#111111;

    KMS["KMS Key: data<br/>(Mã hóa at-rest toàn tầng 03-data)"]

    subgraph ISO["Isolated Data Subnets (10.0.96.0/20 & 10.0.112.0/20)"]
        M_P["RDS MySQL 8.0 Primary (:3306)<br/>gp3, backup 7 ngày, apply_immediately=true"]
        M_S["RDS MySQL Standby (AZ-b)<br/>Đồng bộ đồng thời (prod multi_az=true)"]
        P_P["RDS PostgreSQL 16 Primary (:5432)<br/>gp3, backup 7 ngày, apply_immediately=true"]
        P_S["RDS PostgreSQL Standby (AZ-b)<br/>Đồng bộ đồng thời (prod multi_az=true)"]
        V_P["ElastiCache Valkey 7.2 Primary (:6379)<br/>TLS + auth_token 32 ký tự"]
        V_R["Valkey Replica (AZ-b)<br/>automatic_failover_enabled=true (prod)"]
    end

    subgraph REG["Dịch vụ vùng (Multi-AZ mặc định)"]
        DDB["DynamoDB: retail-store-prod-carts<br/>PAY_PER_REQUEST + PITR + GSI idx_global_customerId"]
        SQS["SQS: retail-store-prod-orders-queue<br/>VisibilityTimeout: 30s, Retention: 4 ngày"]
        DLQ["SQS DLQ: retail-store-prod-orders-dlq<br/>Retention: 14 ngày"]
    end

    M_P -.->|"Failover tự động"| M_S
    P_P -.->|"Failover tự động"| P_S
    V_P -.->|"Failover tự động"| V_R
    SQS -->|"Thất bại >= maxReceiveCount=3"| DLQ
    KMS --- M_P & P_P & V_P & DDB & SQS & DLQ

    class KMS,M_P,P_P,V_P,DDB,SQS,DLQ data;
    class M_S,P_S,V_R stby;
```

**Hình 4.3:** Kết nối dữ liệu, mã hóa KMS và cơ chế Failover / DLQ tại tầng `03-data`. Trên đường dẫn `checkout` → Valkey, cả mã hóa đường truyền (`transit_encryption_enabled = true`) lẫn xác thực `auth_token` đều được kích hoạt bắt buộc. Trên `orders` → SQS, những thông điệp không xử lý thành công sau 3 lần nhận (`maxReceiveCount = 3`) được đẩy sang DLQ và giữ lại 14 ngày để phục vụ điều tra sự cố.

### 4.4. Tầng Compute, Amazon EKS và Autoscaling (`iac/04-eks`, `gitops/apps/retail-store/`)

Cụm Amazon EKS phiên bản `1.36` bật đầy đủ 5 luồng Control Plane Logs (`api`, `audit`, `authenticator`, `controllerManager`, `scheduler`), sử dụng cơ chế xác thực `API` (EKS Access Entries), và cài 5 Core Add-ons (`vpc-cni` bật Prefix Delegation + Network Policy Engine, `coredns` 2 replicas phân tán 2 AZ, `kube-proxy`, `aws-ebs-csi-driver`, `eks-pod-identity-agent`).

```mermaid
flowchart TB
    classDef node fill:#f8f9fa,stroke:#333333,color:#111111;

    subgraph AWSM["AWS-Managed VPC"]
        CP["EKS Control Plane v1.36<br/>Access Entries (API) | 5 Control Plane Logs | KMS Secrets"]
    end

    ENI["Cross-Account ENIs (kubelet :10250 & API Endpoint)"]

    subgraph SYS["System Managed Node Group (2x t3.medium On-Demand, 2 AZ)<br/>Taint: CriticalAddonsOnly=true:NoSchedule | LaunchTemplate IMDS hop=1"]
        S1["Shared System Controllers:<br/>ArgoCD | LBC | ESO | CoreDNS | Metrics Server | Karpenter | EBS CSI*"]
    end

    subgraph KARP["Karpenter v1.15.5 App Nodes (NodePool: app-graviton + SQS Interruption)"]
        K1["EC2NodeClass (Pin AL2023 AMI ID, gp3 30Gi, IMDS hop=1)<br/>ARM64/AMD64 non-burstable >= 4 vCPU (m7g.xlarge, c7g.xlarge, r7g.xlarge, m6i, c6i)<br/>Spot + On-Demand | EKS Pod Identity cho carts, orders, loki"]
    end

    HA["Cơ chế HA cấp Workload (Mỗi microservice: 0 PVC, hoàn toàn stateless)<br/>HPA: minReplicas=2, maxReplicas=6 (CPU 70%)<br/>PDB: minAvailable=1 | TopologySpread: zone (maxSkew=1, ScheduleAnyway)<br/>Probes: startupProbe + readinessProbe + livenessProbe"]

    CP <--> ENI
    ENI --> SYS
    ENI --> KARP
    KARP --> HA

    class CP,ENI,SYS,KARP,K1,HA node;
```

**Hình 4.4:** Phân tách AWS-Managed Control Plane, Data Plane (`System` / `Karpenter 1.15.5`) và cơ chế HA cấp Pod. Nhãn taint `CriticalAddonsOnly=true:NoSchedule` bảo vệ **Shared System Controllers** khỏi workload ứng dụng (`*EBS CSI chỉ phục vụ PVC gp3 cho Prometheus 20Gi, Grafana 5Gi và Loki 10Gi — cả 5 microservices hoàn toàn stateless, dùng 0 PVC`). Toàn bộ image `retail-store-sample-*:1.6.3` và các add-on nền tảng đều là multi-arch (`linux/arm64` và `linux/amd64`), cho phép `NodePool` ưu tiên dòng Graviton non-burstable từ `4 vCPU` trở lên kết hợp pin AMI ID cụ thể trong `EC2NodeClass` để tránh biến động OS ngoài ý muốn.

### 4.5. Cấu trúc IaC 6 tầng và Bàn giao GitOps ArgoCD (`iac/00`–`05`, `gitops/bootstrap/`)

Mã nguồn Terraform tách thành 6 lớp theo thứ tự triển khai từ dưới lên trên; mỗi lớp đọc thông số đầu ra của lớp trước qua `terraform_remote_state` trên S3 và không giữ file `.tfstate` ở thư mục gốc. Lớp `05-platform-addons` cài đặt Helm chart `argo-cd` (`7.7.16`) và `argocd-apps` (`2.0.2`) để tạo Root Application `platform-bootstrap`, từ đó ArgoCD triển khai tuần tự theo trường `argocd.argoproj.io/sync-wave`.

```mermaid
flowchart LR
    classDef tf fill:#f8f9fa,stroke:#333333,color:#111111;
    classDef git fill:#ffffff,stroke:#333333,color:#111111;

    subgraph TF["Terraform 6 Layers (Backend: S3 + use_lockfile=true)"]
        L0["00-bootstrap<br/>S3 State + KMS"] --> L1["01-network<br/>VPC + 2 NAT + Endpoints"]
        L1 --> L2["02-security-edge<br/>KMS + WAFv2 + ECR + ACM"]
        L2 --> L3["03-data<br/>RDS Multi-AZ + Valkey + DDB + SQS"]
        L3 --> L4["04-eks<br/>EKS 1.36 + Pod Identity + Loki S3"]
        L4 --> L5["05-platform-addons<br/>gp3 SC + ArgoCD 7.7.16"]
    end

    L5 --> ROOT["ArgoCD Root App<br/>platform-bootstrap<br/>path: gitops/bootstrap"]

    subgraph W1["sync-wave: 1 (Add-ons lõi)"]
        A1["aws-load-balancer-controller (1.11.0)"]
        A2["external-secrets (0.12.1)"]
        A3["metrics-server (3.12.2)"]
        A4["karpenter (1.15.5)"]
    end

    subgraph W2["sync-wave: 2 (Cấu hình & PLG Observability)"]
        B1["infrastructure-configs<br/>(ClusterSecretStore + Karpenter CRs)"]
        B2["observability-prometheus<br/>(kube-prometheus-stack 67.4.0)"]
        B3["observability-loki<br/>(grafana-community/loki 22.6.0)"]
        B4["observability-alloy<br/>(grafana/alloy 1.17.0)"]
    end

    subgraph W3["sync-wave: 3 (Ứng dụng)"]
        C1["retail-store<br/>(gitops/apps/retail-store)"]
    end

    ROOT --> W1 --> W2 --> W3

    class L0,L1,L2,L3,L4,L5 tf;
    class ROOT,A1,A2,A3,A4,B1,B2,B3,B4,C1 git;
```

**Hình 4.5:** Chuỗi phụ thuộc Terraform 6 tầng và thứ tự `sync-wave` trong ArgoCD App-of-Apps. Việc phân wave đảm bảo `aws-load-balancer-controller`, `external-secrets` (cài CRD) và `karpenter` ở wave `1` chạy ổn định trước khi `ClusterSecretStore`, Karpenter `NodePool`/`EC2NodeClass` và cụm PLG (`observability-prometheus`, `observability-loki`, `observability-alloy`) khởi tạo ở wave `2`, tiếp đến 5 microservices đồng bộ ở wave `3`.

### 4.6. CI/CD, Observability (PLG) và Tự động hóa vận hành

Quy trình kiểm tra liên tục khai báo tại [`.github/workflows/ci.yml`](.github/workflows/ci.yml) chạy tự động trên mỗi lần `push` hoặc `pull_request` vào nhánh `main`, không lưu bất kỳ static AWS key nào nhờ xác thực OIDC tùy chọn (`aws-actions/configure-aws-credentials@v4` khi biến `vars.AWS_ROLE_ARN` được cấu hình). Pipeline kết hợp `terraform fmt/validate` cả 6 lớp (với `.terraform.lock.hcl` khóa đa nền tảng `linux_amd64` + `windows_amd64`), `kubectl kustomize` + `kubeconform -strict` cho `gitops/bootstrap`, `gitops/infrastructure`, `gitops/apps/retail-store`, `helm template` kiểm chứng lược đồ cho `loki` và `alloy`, `trivy config` (`aquasecurity/trivy-action@v0.35.0`, `--severity HIGH,CRITICAL --exit-code 1` kèm `.trivyignore` ghi rõ ngoại lệ `AWS-0040`/`AWS-0041` trên EKS Public API endpoint) và `bash -n scripts/*.sh`.

```mermaid
flowchart LR
    classDef ci fill:#f8f9fa,stroke:#333333,color:#111111;
    classDef cd fill:#ffffff,stroke:#333333,color:#111111;

    Dev["Kỹ sư Push / PR -> GitHub main"] --> J1["Job: terraform-validate<br/>TF 1.16.4: fmt -check -recursive<br/>init -backend=false + validate (6 layers)"]
    Dev --> J2["Job: gitops-and-security-validate<br/>kustomize + kubeconform -strict (3 targets)<br/>helm template Loki/Alloy + trivy exit-code 1 + bash -n"]
    Dev --> J3["Job: aws-oidc-verify (Nếu có AWS_ROLE_ARN)<br/>IAM OIDC id-token -> aws sts get-caller-identity"]

    J1 & J2 --> Repo["GitHub Repository (main)<br/>Single Source of Truth"]
    Repo -->|"Poll / Refresh"| Argo["ArgoCD Controller<br/>automated: prune=true, selfHeal=true"]
    Argo -->|"So sánh & Đồng bộ"| Cluster["EKS Cluster<br/>Phát hiện drift -> Tự hoàn nguyên"]

    class Dev,J1,J2,J3 ci;
    class Repo,Argo,Cluster cd;
```

**Hình 4.6:** Quy trình kiểm tra tĩnh CI (`.github/workflows/ci.yml`) và vòng lặp đồng bộ GitOps. Nếu có thao tác chỉnh sửa trực tiếp tài nguyên Kubernetes bằng tay trên cụm gây sai lệch (drift) so với nhánh `main`, chính sách `selfHeal: true` của ArgoCD tự động đưa trạng thái cụm quay về đúng manifest trong Git.

Về giám sát vận hành, kiến trúc sử dụng trọn bộ **PLG (Prometheus – Loki – Grafana)** ngay trong `gitops/bootstrap/`: `kube-prometheus-stack` (`67.4.0`) thu thập chỉ số và bổ sung `additionalDataSources` trỏ về `http://loki.monitoring.svc.cluster.local:3100`; `app-loki.yaml` dùng chart OSS `grafana-community/loki` (`22.6.0`, Loki `3.7.11`) ở chế độ `SingleBinary` (`TSDB v13`) đẩy chunk/index lên Amazon S3 qua VPC Gateway Endpoint và EKS Pod Identity (`namespace: monitoring`, `sa: loki`); `app-alloy.yaml` triển khai `Grafana Alloy` (`1.17.0`, thay thế Promtail đã EOL từ 02/03/2026) dạng `DaemonSet` thu thập log container theo từng node qua Kubernetes API (không mount `hostPath` đặc quyền) với RBAC tối thiểu (`pods`, `pods/log`, `namespaces`).

```mermaid
flowchart LR
    classDef active fill:#f8f9fa,stroke:#333333,color:#111111;

    subgraph Targets["Nguồn dữ liệu trong cụm EKS"]
        Pods["5 Microservices (/actuator/prometheus)<br/>& System Pods"]
        Nodes["Worker Nodes (node-exporter)<br/>& K8s API (kube-state-metrics, pods/log)"]
    end

    subgraph Deployed["PLG Stack trong gitops/bootstrap/ (sync-wave: 2)"]
        Prom["Prometheus (67.4.0)<br/>PVC 20Gi gp3 | Retention 7d"]
        AM["Alertmanager<br/>Xử lý cảnh báo"]
        Alloy["Grafana Alloy (1.17.0 DaemonSet)<br/>Minimal RBAC (no hostPath)"]
        Loki["Grafana Loki (22.6.0 / 3.7.11)<br/>SingleBinary TSDB v13 + PVC 10Gi gp3"]
        S3["Amazon S3 Loki Bucket<br/>(Gateway VPCE + Pod Identity)"]
        Graf["Grafana (ClusterIP)<br/>PVC 5Gi gp3 | Datasource: Prom + Loki"]
        Prom --> AM
        Prom --> Graf
        Alloy -->|"Push :3100"| Loki
        Loki --> S3
        Loki -->|"Query :3100"| Graf
    end

    Pods & Nodes -->|"Scrape Metrics"| Prom
    Pods -->|"K8s API pods/log"| Alloy

    class Pods,Nodes,Prom,AM,Alloy,Loki,S3,Graf active;
```

**Hình 4.7:** Kiến trúc thu thập dữ liệu quan sát **PLG (`Prometheus + Loki S3 + Grafana Alloy`)**. Toàn bộ chỉ số hệ thống lưu tại EBS `gp3` (Prometheus 20Gi, Grafana 5Gi), log ứng dụng thu qua Grafana Alloy → Loki TSDB v13 → Amazon S3 (Gateway Endpoint miễn phí), hoàn toàn tách biệt với CloudWatch Logs (chỉ thu VPC Flow Logs và EKS Control Plane Logs).

---

## Chương 5: Kiểm thử, vận hành thực tế và đánh giá chi phí

### 5.1. Ma trận trạng thái kiểm chứng thực tế

Bảng kiểm chuẩn dưới đây đối chiếu trạng thái từng thành phần theo chuẩn Production duy nhất (`ap-southeast-1`, `prod.tfvars`) dựa trực tiếp trên `docs/evidence/static-validation-prod.log`. Mọi hạng mục runtime trên vùng `ap-southeast-1` được đánh dấu rõ `[Chờ thực nghiệm]` cho đến khi chạy Giai đoạn triển khai thật và ghi nhận kết quả tại `docs/evidence/prod-live-verify.log`.

| Thành phần | Đã viết code | Đã kiểm tra tĩnh (`prod`) | Đã deploy AWS (`ap-southeast-1`) | Đã verify runtime | Nguồn bằng chứng |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `iac/00-bootstrap` | Có | Đạt (`fmt` + `validate` + `trivy`) | `[Chờ thực nghiệm]` | `[Chờ thực nghiệm]` | `static-validation-prod.log` |
| `iac/01-network` (2 NAT GW + 5 Interface Endpoints) | Có | Đạt (`fmt` + `validate` + `trivy`, 0 lỗi) | `[Chờ thực nghiệm]` | `[Chờ thực nghiệm]` | `static-validation-prod.log` |
| `iac/02-security-edge` (KMS + WAFv2 + 5 ECR + ACM DNS) | Có | Đạt (`fmt` + `validate` + `trivy`) | `[Chờ thực nghiệm]` | `[Chờ thực nghiệm]` | `static-validation-prod.log` |
| `iac/03-data` (RDS Multi-AZ + Valkey 2-AZ + DDB + SQS + SM) | Có | Đạt (`fmt` + `validate` + `trivy`) | `[Chờ thực nghiệm]` | `[Chờ thực nghiệm]` | `static-validation-prod.log` |
| `iac/04-eks` (`1.36` + Pod Identity + Loki S3 + SQS Interruption) | Có | Đạt (`fmt` + `validate`, `.trivyignore` `AWS-0040`/`AWS-0041`) | `[Chờ thực nghiệm]` | `[Chờ thực nghiệm]` | `static-validation-prod.log` |
| `iac/05-platform-addons` (`gp3` SC + ArgoCD `7.7.16`) | Có | Đạt (`fmt` + `validate` + `trivy`) | `[Chờ thực nghiệm]` | `[Chờ thực nghiệm]` | `static-validation-prod.log` |
| `gitops/bootstrap` & `infrastructure` (`Karpenter 1.15.5`, LBC, ESO, Metrics) | Có | Đạt (`kustomize` 505 + 87 dòng + `kubeconform` + `trivy`) | `[Chờ thực nghiệm]` | `[Chờ thực nghiệm]` | `static-validation-prod.log` |
| `PLG Stack` (`Prometheus 67.4.0` + `Loki 22.6.0` + `Alloy 1.17.0`) | Có | Đạt (`helm template` + `kubeconform`: Loki `8/8`, Alloy `6/6`) | `[Chờ thực nghiệm]` | `[Chờ thực nghiệm]` | `static-validation-prod.log` |
| `gitops/apps/retail-store` (TLS 1.3 + `NetworkPolicy` Pod Identity) | Có | Đạt (`kustomize` 1069 dòng + `kubeconform -strict`: 39 valid, 3 CRDs + `trivy`) | `[Chờ thực nghiệm]` | `[Chờ thực nghiệm]` | `static-validation-prod.log` |
| `scripts/*.sh` (`00`, `01`, `02 --mode prod`, `03-print-dns`, `99`) | Có | Đạt (`bash -n` cả 5 scripts) | Không áp dụng | `[Chờ thực nghiệm]` | `static-validation-prod.log` |
| `.github/workflows/ci.yml` (`trivy-action@v0.35.0` + multi-platform `.terraform.lock.hcl`) | Có | Đạt (đồng bộ 100% với `01-validate-all.sh`) | Không áp dụng | `[Chờ thực nghiệm trên push main]` | `.github/workflows/ci.yml` |

### 5.2. Kịch bản kiểm thử HA, Failover và Bảo mật (`scripts/02-ha-test-suite.sh --mode prod`)

Script `scripts/02-ha-test-suite.sh --mode prod` (phối hợp với `scripts/03-print-dns-records.sh`) tự động thực thi chuỗi kiểm thử Production trên vùng `ap-southeast-1` và ghi nhận log vào `docs/evidence/prod-live-verify.log`. Sau khi nghiệm thu, `scripts/99-safe-destroy.sh` xóa Ingress, giải phóng ALB/ENI, gỡ `NodePool`/`EC2NodeClass`, làm rỗng bucket S3 của Loki và hủy ngược tầng `05` → `01`.

```mermaid
flowchart LR
    classDef test fill:#f8f9fa,stroke:#333333,color:#111111;
    classDef clean fill:#ffffff,stroke:#333333,color:#111111;

    subgraph Suite["Kịch bản kiểm thử Production (02-ha-test-suite.sh --mode prod)"]
        T1["1. PSS restricted & Pod Identity<br/>Từ chối privileged: true<br/>Check 169.254.170.23 & chặn IMDS"]
        T2["2. Node AZ, HPA, PDB & Endpoints<br/>Check 2 AZ, MAX_PODS > 17<br/>nslookup Interface Endpoints 10.0.x.x"]
        T3["3. Drain 1 AZ & Multi-AZ Failover<br/>Drain AZ-a App Nodes & RDS/Valkey failover<br/>Đo RTO + HTTP non-200 + Karpenter burst"]
        T4["4. PLG, TLS 1.3 & WAFv2<br/>Loki API log retail-store<br/>dig CNAME, curl TLS 1.3 & WAF 403"]
    end

    subgraph Teardown["Chuỗi Teardown an toàn (99-safe-destroy.sh)"]
        D1["Xóa Ingress & chờ 30s<br/>(LBC gỡ ALB, tránh kẹt SG/ENI)"] --> D2["Làm rỗng S3 bucket Loki<br/>& gỡ NodePool/EC2NodeClass"]
        D2 --> D3["Terraform destroy ngược<br/>05 -> 04 -> 03 -> 02 -> 01"]
        D3 --> D4["Xác minh 0 tài nguyên sống<br/>(Giữ 00-bootstrap S3 state)"]
    end

    Suite --> Teardown

    class T1,T2,T3,T4 test;
    class D1,D2,D3,D4 clean;
```

**Hình 5.1:** Kịch bản kiểm thử Production HA/Bảo mật và trình tự hủy hạ tầng an toàn. Việc xóa `Ingress` trước khi chạy `terraform destroy` là bước bắt buộc để AWS Load Balancer Controller thu hồi ENI và Security Group của ALB; làm rỗng bucket S3 của Loki trước khi phá hủy `04-eks` giúp tránh lỗi `BucketNotEmpty`.

| Kịch bản kiểm thử | Chỉ tiêu xác nhận | Trạng thái (`prod`) |
| :--- | :--- | :--- |
| **1. Pod Security Admission (`restricted`)** | `kubectl run` với `privileged: true` trong namespace `retail-store` bị từ chối ngay. | `[Chờ thực nghiệm]` |
| **2. EKS Pod Identity & Khóa IMDS** | `carts` & `orders` nhận `AWS_CONTAINER_CREDENTIALS_FULL_URI` (`169.254.170.23`); probe `169.254.169.254` bị chặn. | `[Chờ thực nghiệm]` |
| **3. Drain toàn bộ App nodes `ap-southeast-1a`** | `0` pod `Pending` toàn cụm, `10/10` pod `retail-store` đạt `1/1 Running` trên `ap-southeast-1b`, HTTP khả dụng liên tục. | `[Chờ thực nghiệm]` |
| **4. RDS MySQL/PG & Valkey Multi-AZ Failover** | `aws rds reboot-db-instance --force-failover` & `aws elasticache test-failover` kèm vòng lặp `curl` đo RTO và HTTP error rate. | `[Chờ thực nghiệm]` |
| **5. PLG Observability (`Alloy -> Loki -> S3`)** | Pod `loki` & `alloy` chạy xanh; truy vấn Loki API `/loki/api/v1/query_range` trả về stream log thật của `retail-store`. | `[Chờ thực nghiệm]` |
| **6. HTTPS TLS 1.3 (ACM CNAME) & WAFv2** | `dig CNAME` hợp lệ, HTTP `:80` redirect `443`, `curl --tlsv1.3` trả `HTTP 200`; SQLi/XSS/LFI trả `HTTP 403`. | `[Chờ thực nghiệm]` |
| **7. Private ECR, Interface Endpoints & Karpenter `1.15.5`** | `nslookup` `ecr`/`sts`/`secretsmanager`/`sqs` ra IP dải `10.0.0.0/16`; tải vượt HPA `70%` kích hoạt Karpenter scale-out và consolidation. | `[Chờ thực nghiệm]` |

### 5.3. Phân tích chi phí vận hành (FinOps `prod.tfvars` tại `ap-southeast-1`)

Các con số dưới đây là **ước tính tham khảo** cho 730 giờ chạy liên tục mỗi tháng dựa trên đơn giá công bố vùng `ap-southeast-1` (`prod.tfvars`), chưa bao gồm lưu lượng Data Transfer Out biến động theo tải thực tế. Khi triển khai kiểm thử thực nghiệm theo phiên (2–4 giờ) rồi hủy sạch qua `scripts/99-safe-destroy.sh`, chi phí thực trả theo mô hình Pay-as-you-go chỉ khoảng **~\$0.81 – \$0.96/giờ** (**~\$1.6 – \$3.8** cho một phiên kiểm thử hoàn chỉnh).

| Thành phần hạ tầng | Thông số Production (`ap-southeast-1`, 2-AZ HA) | Ước tính 24/7 (/tháng) |
| :--- | :--- | :--- |
| EKS Control Plane | 1 cluster (`1.36`) | ~\$73 |
| NAT Gateway | 2 NAT GW độc lập trên 2 AZ (`single_nat_gateway=false`) | ~\$86 |
| VPC Interface Endpoints | 5 endpoints (`ecr.api`, `ecr.dkr`, `sts`, `sm`, `sqs`) × 2 AZ | ~\$73 |
| Worker Nodes (System + App) | 2 × `t3.medium` System + Karpenter `m7g`/`c7g.xlarge` (`>= 4 vCPU`, Spot/OD) | ~\$160–\$240 |
| RDS MySQL + RDS PostgreSQL | 2 × `db.t4g.small` Multi-AZ | ~\$110 |
| ElastiCache for Valkey | 2 × `cache.t4g.small` Multi-AZ (`automatic_failover=true`) | ~\$52 |
| EBS `gp3` + S3 Loki | 35 GiB EBS `gp3` (Prometheus 20Gi, Grafana 5Gi, Loki 10Gi) + S3 (lifecycle 30d) | ~\$5–\$10 |
| ALB + WAFv2 + 5 Private ECR + SQS + DDB + CloudWatch Logs | Flow Logs (30d) + Control Plane Logs (30d) + ACM (`\$0`) | ~\$35–\$55 |
| **Tổng ước tính (chạy 24/7)** | | **~\$594 – \$699 / tháng** |

Bảng trên tách rạch ròi ba kênh lưu trữ dữ liệu vận hành: (1) **AWS CloudWatch Logs** chỉ thu VPC Flow Logs và 5 luồng EKS Control Plane Logs bên ngoài cụm; (2) **Amazon EBS `gp3`** gắn PVC đơn AZ phục vụ TSDB cục bộ của Prometheus (`20Gi`), SQLite của Grafana (`5Gi`) và chỉ mục ngắn hạn của Loki (`10Gi`); (3) **Amazon S3 (`aws_s3_bucket.loki`)** lưu trữ lâu dài chunk/index log ứng dụng từ Grafana Alloy qua S3 Gateway VPC Endpoint miễn phí.

### 5.4. Nhật ký sự cố kỹ thuật và cách xử lý

Bảng dưới đây ghi nhận các vấn đề kỹ thuật cốt lõi được phát hiện trong quá trình xây dựng mã nguồn, cấu hình bảo mật/WAF và khắc phục CI/CD:

| STT | Vấn đề kỹ thuật phát hiện | Nguyên nhân gốc | Cách khắc phục & Bài học |
| :--- | :--- | :--- | :--- |
| 1 | `Karpenter 1.1.1` không tương thích K8s `1.36` | Karpenter `1.1.1` chỉ hỗ trợ tới K8s `1.32`, gây lỗi tương thích API khi ghép vào cụm EKS `1.36` | Nâng chart lên `1.15.5`, cấu hình `NodePool` ưu tiên dòng non-burstable từ `4 vCPU` (`m7g.xlarge`, `c7g.xlarge`) và pin AMI ID trong `EC2NodeClass`. |
| 2 | Chuỗi DSN MySQL của `catalog` (Go) nhạy cảm với ký tự đặc biệt | `src/catalog/repository/repository.go` nối mật khẩu bằng `fmt.Sprintf` không qua URL-encoding | Đặt `special = false` cho `random_password.catalog_db` (`24` ký tự chữ-số) và bật `apply_immediately = true` trên RDS. |
| 3 | Thiếu quy tắc WAF cho SQL Injection & Metrics cho HPA | Bộ rule `CommonRuleSet` và `KnownBadInputsRuleSet` chưa bao phủ đầy đủ SQLi; cụm thiếu `metrics-server` để HPA đọc CPU | Bổ sung `AWSManagedRulesSQLiRuleSet` (priority `25`) trong `02-security-edge/main.tf` và `app-metrics-server.yaml` (`3.12.2`) ở `sync-wave: 1`. |
| 4 | CI GitHub Actions fail cả 2 job chính | (a) `.terraform.lock.hcl` ở `02-security-edge` & `04-eks` thiếu hash `zh:` đa nền tảng nên `ubuntu-latest` từ chối provider; (b) `aquasecurity/trivy-action@0.29.0` thiếu tiền tố `v` khiến runner fail ở `Set up job` | Đồng bộ 15 hash `zh:` chính thức vào tất cả `.terraform.lock.hcl`, nâng action lên `aquasecurity/trivy-action@v0.35.0`, và bổ sung `.trivyignore` cho 2 ngoại lệ có chủ đích `AWS-0040`/`AWS-0041`. |

---

## Chương 6: Kết luận và hướng phát triển

### 6.1. Đối chiếu kết quả đạt được với mục tiêu đề ra
- **Mục tiêu 1 (IaC Production 2-AZ đồng nhất):** Hoàn thành 6 lớp Terraform (`00-bootstrap` đến `05-platform-addons`) chuẩn hóa về một tệp `iac/envs/prod.tfvars` (`ap-southeast-1`), vượt qua kiểm tra `terraform fmt`, `terraform validate`, `trivy config` (`0` lỗi chưa miễn trừ) và khóa `.terraform.lock.hcl` đa nền tảng cho CI.
- **Mục tiêu 2 (Ứng dụng phi trạng thái & bảo mật đa tầng):** Đóng gói 5 microservices `retail-store-sample-app` (`v1.6.3`) với `HPA`, `PDB`, `TopologySpread`, `PSS restricted`, `NetworkPolicy` khóa chặt Host IMDS (chỉ mở `169.254.170.23:80` cho EKS Pod Identity), và Ingress TLS 1.3 gắn AWS WAFv2.
- **Mục tiêu 3 (GitOps & PLG Observability):** Tích hợp ArgoCD App-of-Apps điều phối `Karpenter 1.15.5`, LBC, ESO, Metrics Server cùng stack PLG hoàn chỉnh (`kube-prometheus-stack 67.4.0` + `grafana-community/loki 22.6.0` S3 + `grafana/alloy 1.17.0`).
- **Mục tiêu 4 (CI/CD & Kiểm thử tự động):** Pipeline GitHub Actions và 5 script vận hành vượt qua toàn bộ kiểm tra tĩnh tại `docs/evidence/static-validation-prod.log`; các bài kiểm thử runtime trực tiếp trên `ap-southeast-1` sẵn sàng thực thi qua `scripts/02-ha-test-suite.sh --mode prod`.

### 6.2. Hạn chế và đánh đổi kiến trúc hiện tại
1. **Chưa hoàn tất kiểm chứng runtime trên `ap-southeast-1`:** Toàn bộ tầng mạng 2-AZ, EKS `1.36`, Pod Identity, Karpenter `1.15.5`, PLG live, HTTPS TLS 1.3 (ClouDNS/ACM) và Multi-AZ failover RDS/Valkey đã đạt kiểm tra tĩnh nhưng đang chờ phiên chạy thực nghiệm để ghi nhận số liệu vào `docs/evidence/prod-live-verify.log` (`[Chờ thực nghiệm]`).
2. **Đánh đổi 2 AZ so với 3 AZ chuẩn doanh nghiệp lớn:** Triển khai trên 2 AZ giảm một phần ba chi phí NAT Gateway và node dự phòng so với chuẩn 3 AZ, nhưng đòi hỏi dự phòng đủ dung lượng cụm để hấp thụ toàn bộ tải khi mất 1 AZ (50% vùng khả dụng).
3. **Đánh đổi tính HA của tầng điều phối và lưu trữ Prometheus nội cụm:** Đặt `ArgoCD` ngay trong cụm workload giúp đơn giản hóa bootstrap đồ án nhưng chưa đạt chuẩn hub-and-spoke (quản lý đa cụm từ Management Cluster riêng kèm Redis HA 3 node); tương tự, `kube-prometheus-stack` dùng PVC `gp3` (Single-AZ) và Grafana SQLite đơn bản ghi thay vì tách sang Amazon Managed Service for Prometheus (AMP) / Thanos / Mimir và Grafana stateless kết nối RDS PostgreSQL.

### 6.3. Hướng phát triển
1. **Chuyển đổi lên Kubernetes Gateway API & Triển khai lũy tiến:** Áp dụng Gateway API tích hợp AWS Load Balancer Controller hoặc Amazon VPC Lattice để phân tách quyền quản trị hạ tầng mạng và định tuyến dịch vụ, kết hợp phân phối lưu lượng theo trọng số với Prometheus metrics để tự động rollback khi phát hiện lỗi HTTP 5xx.
2. **Tối ưu khả năng chống chịu sự cố AZ & mở rộng nhanh:** Bổ sung `pause-pods` (`PriorityClass -1`) giữ sẵn dung lượng đệm cho Karpenter khi có đột biến lưu lượng và tích hợp **Amazon Application Recovery Controller (ARC) Zonal Shift** để cắt lưu lượng khỏi một AZ lỗi ở tầng cân bằng tải trong vài chục giây.
3. **Tách Observability chuẩn Multi-AZ:** Chuyển Prometheus sang ghi dài hạn lên Amazon Managed Service for Prometheus (AMP) hoặc Mimir/Thanos trên S3 và kết nối Grafana với RDS PostgreSQL để không phụ thuộc ổ đĩa EBS gắn theo một AZ.

---

## Tài liệu tham khảo

1. Amazon Web Services, *Amazon EKS Best Practices Guides — Security, Reliability, and Networking*, https://aws.github.io/aws-eks-best-practices/
2. AWS Containers, *Retail Store Sample Application (`v1.6.3`)*, GitHub Repository, https://github.com/aws-containers/retail-store-sample-app/tree/v1.6.3
3. Karpenter Project, *Karpenter Documentation (`v1` API — `NodePool` & `EC2NodeClass`)*, https://karpenter.sh/docs/
4. Argo Project, *ArgoCD Declarative GitOps & App-of-Apps Pattern*, https://argo-cd.readthedocs.io/
5. HashiCorp, *Terraform S3 Backend (`use_lockfile`) and AWS Provider Documentation*, https://developer.hashicorp.com/terraform/language/backend/s3
6. External Secrets Operator, *AWS Secrets Manager Provider & ClusterSecretStore*, https://external-secrets.io/
7. Grafana Labs & Grafana Community, *Loki Helm Chart (`grafana-community/helm-charts`) & Grafana Alloy Documentation*, https://grafana.com/docs/alloy/
8. Kubernetes Authors, *Pod Security Standards (`restricted`) & Network Policies*, https://kubernetes.io/docs/concepts/security/pod-security-standards/

---

## Phụ lục

### Phụ lục A: Tóm lược tệp bằng chứng kiểm tra tĩnh `docs/evidence/static-validation-prod.log`

Chạy lúc `2026-12-20T06:33:31Z`:
- `terraform fmt -check -recursive iac` → `[PASS]`
- `terraform validate` cả 6 lớp (`00-bootstrap` đến `05-platform-addons`) → `Success! The configuration is valid.`
- `kubectl kustomize` + `kubeconform -strict`: `gitops/bootstrap` (`505` dòng, `9` CRDs skipped), `gitops/infrastructure` (`87` dòng, `3` CRDs skipped), `gitops/apps/retail-store` (`1069` dòng: `39` valid, `3` CRDs skipped) → `[PASS]`
- `helm template` + `kubeconform -strict`: `grafana-community/loki` `22.6.0` (`8` resources valid) và `grafana/alloy` `1.17.0` (`6` resources valid) → `[PASS]`
- `trivy config --severity HIGH,CRITICAL --exit-code 1` (trên `iac/` và `gitops/`, dùng `.trivyignore` cho 2 ngoại lệ có chủ đích `AWS-0040`/`AWS-0041`) → `[PASS]` (`0` lỗi chưa miễn trừ)
- `bash -n scripts/*.sh` cả 5 tệp (`00-preflight-check.sh`, `01-validate-all.sh`, `02-ha-test-suite.sh`, `03-print-dns-records.sh`, `99-safe-destroy.sh`) → `[PASS]`

### Phụ lục B: Cây thư mục dự án và bảng cấu hình Production (`iac/envs/prod.tfvars`)

```text
.
├── .github/workflows/ci.yml        # CI kiểm tra Terraform, kubeconform, Helm Loki/Alloy, Trivy, bash -n
├── .trivyignore                    # Ghi rõ lý do từng mã ngoại lệ (AWS-0040, AWS-0041)
├── iac/
│   ├── 00-bootstrap/               # S3 remote state bucket + KMS
│   ├── 01-network/                 # VPC 10.0.0.0/16, 6 subnets, 2 NAT GW, Endpoints, Flow Logs (30d)
│   ├── 02-security-edge/           # KMS (eks, data), WAFv2, 5 Private ECR, ACM TLS 1.3 (DNS ngoài / Route 53)
│   ├── 03-data/                    # RDS MySQL/PG Multi-AZ, Valkey 7.2 Multi-AZ, DynamoDB, SQS+DLQ, Secrets Manager
│   ├── 04-eks/                     # EKS 1.36, Access Entries, Pod Identity, System NodeGroup, Loki S3 bucket
│   ├── 05-platform-addons/         # StorageClass gp3 + Helm ArgoCD + Root Application
│   └── envs/prod.tfvars            # Cấu hình Production duy nhất (ap-southeast-1)
├── gitops/
│   ├── bootstrap/                  # ArgoCD Applications theo sync-wave (1..3, gồm karpenter, app-loki, app-alloy)
│   ├── infrastructure/             # ClusterSecretStore, Karpenter NodePool/EC2NodeClass & observability values (Loki, Alloy)
│   └── apps/retail-store/          # 5 microservices v1.6.3, ESO, HPA, PDB, NetworkPolicy Pod Identity, Ingress TLS 1.3
├── scripts/                        # 00-preflight-check.sh, 01-validate-all.sh, 02-ha-test-suite.sh, 03-print-dns-records.sh, 99-safe-destroy.sh
├── docs/evidence/                  # static-validation-prod.log (cùng các log tham chiếu trước)
├── .gitignore                      # Loại trừ .env*, *.tfstate*, *.pem, *.key
└── BAO_CAO_TONG_KET_TRIEN_KHAI_AWS_EKS.md
```

| Biến / Tham số cấu hình | Giá trị Production (`iac/envs/prod.tfvars`) |
| :--- | :--- |
| `aws_region` / `environment` | `ap-southeast-1` / `prod` |
| `domain_name` / `certificate_arn` / `create_route53_zone` | `app.retail-store-project.cloud-ip.cc` / `""` / `false` (hỗ trợ CNAME ngoài ClouDNS hoặc bật Route 53) |
| Cơ chế xác thực Pod & `NetworkPolicy` | `EKS Pod Identity` (`169.254.170.23:80`, khóa hoàn toàn IMDS `169.254.169.254`) |
| Cơ chế mở rộng Worker Node | `System: 2 × t3.medium` + `Karpenter 1.15.5` (ARM64/AMD64 non-burstable `>= 4 vCPU`, pin AMI ID, Spot/OD) |
| `single_nat_gateway` | `false` (2 NAT GW độc lập trên 2 AZ) |
| `enable_interface_endpoints` | `true` (`ecr.api`, `ecr.dkr`, `sts`, `secretsmanager`, `sqs`) |
| `enable_private_ecr` | `true` (5 repositories, `scan_on_push = true`, KMS) |
| `enable_waf` | `true` (Common + KnownBadInputs + SQLi + RateLimit 2000) |
| `rds_multi_az` & `rds_instance_class` | `true`, `db.t4g.small` (MySQL `8.0` & PostgreSQL `16`) |
| `valkey_num_cache_clusters` & `multi_az_enabled` | `2`, `true` (`cache.t4g.small`, `automatic_failover_enabled = true`) |
| `eks_cluster_version` | `1.36` |
| `flow_log_retention_days` / `control_plane_log_retention_days` | `30` / `30` |
