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
| **Kho mã nguồn** | `https://github.com/DucThinhIsMeX/retail-store-app-k8s-microservices-platform` |
| **Cấu hình triển khai duy nhất (`prod.tfvars`)** | AWS (Pay-as-you-go), vùng `us-east-1` (N. Virginia), 2 Availability Zones (`us-east-1a`, `us-east-1b`) |

---

## Tóm tắt đồ án (Tiếng Việt)

Đồ án thiết kế và xây dựng một nền tảng vận hành ứng dụng microservices trên Amazon EKS theo chuẩn AWS Cloud-Native 2-AZ High Availability tại vùng `us-east-1`, tách bạch hoàn toàn lớp tính toán phi trạng thái (stateless) bên trong Kubernetes khỏi các dịch vụ lưu trữ có trạng thái (stateful) do AWS quản lý. Toàn bộ hạ tầng được mã hóa bằng Terraform phân thành 6 tầng phụ thuộc tuyến tính (`00-bootstrap` đến `05-platform-addons`), sử dụng backend S3 remote state và tham số hóa thống nhất qua cấu hình sản xuất duy nhất tại `iac/envs/prod.tfvars` (hỗ trợ chuyển vùng sang `ap-southeast-1` qua biến `aws_region`).

Tầng ứng dụng đóng gói 5 microservices đa ngôn ngữ từ `aws-containers/retail-store-sample-app` phiên bản `v1.6.3` trên Amazon EKS `1.36` (`2` System node `t3.medium` cố định + `4–6` App node `t3.medium` tách theo 2 AZ `app-a`/`app-b`, tích hợp `Cluster Autoscaler v1.36.2` và `NodeConfig maxPods: 110`), bàn giao tự động qua ArgoCD App-of-Apps, thu thập log và chỉ số theo mô hình PLG (`kube-prometheus-stack 67.4.0` + `observability-loki 22.6.0` S3 + `grafana/alloy 1.17.0`), đồng thời bảo vệ biên bằng AWS WAFv2 cùng chứng chỉ ACM HTTPS TLS 1.3 (hỗ trợ DNS ngoài không tốn phí Route 53 Hosted Zone). Quy trình kiểm tra tĩnh IaC/GitOps và bảo mật được tự động hóa đồng bộ trên GitHub Actions CI.

## Abstract (English)

This capstone project designs and builds a two-Availability-Zone High Availability Kubernetes microservices platform on Amazon EKS in `us-east-1`, cleanly separating stateless Kubernetes workloads from AWS-managed stateful persistence and messaging services. Infrastructure is codified across six modular Terraform layers (`00-bootstrap` through `05-platform-addons`) backed by an S3 remote state store and configured through `iac/envs/prod.tfvars`.

The workload layer packages the five polyglot microservices of `aws-containers/retail-store-sample-app` (`v1.6.3`) on Amazon EKS `1.36` (`2` fixed System `t3.medium` nodes + `4–6` App `t3.medium` nodes split across per-AZ groups `app-a`/`app-b` with `Cluster Autoscaler v1.36.2` and `NodeConfig maxPods: 110`) via ArgoCD App-of-Apps, integrates a full PLG observability stack (`kube-prometheus-stack 67.4.0`, S3-backed `Loki 22.6.0`, and `Grafana Alloy 1.17.0`), and enforces edge security with AWS WAFv2 and ACM HTTPS TLS 1.3 (supporting external CNAME DNS validation without Route 53 Hosted Zone fees), backed by automated IaC and GitOps static/security checks in GitHub Actions CI.

---

## Danh mục hình ảnh

- **Hình 1.1:** Phạm vi và luồng vận hành tổng quan của nền tảng
- **Hình 2.1:** Đối chiếu bài toán Quorum 2-AZ giữa Amazon MQ RabbitMQ và Amazon SQS + DLQ
- **Hình 3.1:** Kiến trúc tổng thể hạ tầng AWS Cloud-Native 2-AZ
- **Hình 3.2:** Kiến trúc chi tiết 5 microservices `retail-store-sample-app` (`v1.6.3`) và ánh xạ AWS Managed Services
- **Hình 4.1:** Quy hoạch VPC `10.0.0.0/16`, bảng định tuyến và VPC Endpoints trên 2 AZ
- **Hình 4.2:** Mô hình phòng thủ nhiều lớp (Defense in Depth), luồng Secret và xác thực IAM
- **Hình 4.3:** Kết nối dữ liệu, mã hóa KMS và cơ chế Failover / DLQ tại tầng `03-data`
- **Hình 4.4:** Phân tách Node Group hệ thống, `app-a`/`app-b` kèm `Cluster Autoscaler` và cơ chế HA cấp Pod
- **Hình 4.5:** Chuỗi phụ thuộc Terraform 6 tầng và thứ tự `sync-wave` trong ArgoCD App-of-Apps
- **Hình 4.6:** Quy trình kiểm tra tĩnh CI (`.github/workflows/ci.yml`) và vòng lặp đồng bộ GitOps
- **Hình 4.7:** Kiến trúc thu thập dữ liệu quan sát PLG (`Prometheus + Loki S3 + Grafana Alloy`)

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
Đề tài tập trung giải quyết bốn mục tiêu kỹ thuật:
1. Chuẩn hóa quy trình cấp phát hạ tầng AWS 2-AZ Production bằng Terraform phân tầng (`iac/envs/prod.tfvars`), sử dụng backend S3 remote state và khả năng tách biệt theo từng lớp tài nguyên.
2. Đóng gói và vận hành 5 microservices của `retail-store-sample-app` (`v1.6.3`) hoàn toàn phi trạng thái trên Amazon EKS, giao tiếp tới RDS MySQL, RDS PostgreSQL, ElastiCache Valkey, DynamoDB và SQS qua cơ chế quản lý bí mật tập trung và xác thực IAM tối thiểu quyền.
3. Thiết lập phòng thủ nhiều lớp từ biên mạng (HTTPS TLS 1.3 ACM, AWS WAFv2, ALB) vào tới từng pod (`NetworkPolicy`, `Pod Security Standards` mức `restricted`, mã hóa KMS).
4. Thiết lập luồng CI kiểm tra tĩnh (`terraform validate`, `kubeconform`, `trivy`) và GitOps CD (ArgoCD App-of-Apps + PLG Observability), kết hợp quy trình tự động co giãn pod/node và dọn dẹp hạ tầng theo thứ tự an toàn.

### 1.3. Phạm vi, đối tượng và kiến trúc Production chuẩn
Trọng tâm của đồ án là **nền tảng CI/CD, IaC và vận hành Kubernetes**, không phát triển lại mã nguồn nghiệp vụ của 5 microservices (sử dụng image đa kiến trúc chính thức `v1.6.3` từ `public.ecr.aws/aws-containers`, đồng thời tích hợp biến `enable_private_ecr` trong `02-security-edge` nếu cần nhân bản sang Private ECR). Cấu hình mặc định của mã nguồn (`iac/envs/prod.tfvars`) đặt tại vùng `us-east-1` (`us-east-1a`, `us-east-1b`) nhằm tối ưu đơn giá theo giờ Pay-as-you-go, đồng thời hỗ trợ chuyển sang `ap-southeast-1` qua biến `aws_region`:
- **Mạng & Biên bảo mật:** 2 NAT Gateway độc lập trên 2 AZ (`single_nat_gateway = false`), 5 VPC Interface Endpoints (`ecr.api`, `ecr.dkr`, `sts`, `secretsmanager`, `sqs`), 2 Gateway Endpoints (`s3`, `dynamodb`), AWS WAFv2 và chứng chỉ ACM HTTPS TLS 1.3 gắn tên miền `app.retail-store-project.cloud-ip.cc` qua ClouDNS.
- **Dữ liệu & Tính toán:** RDS MySQL `8.0` và PostgreSQL `16` Multi-AZ (`db.t4g.small`), ElastiCache Valkey `7.2` Multi-AZ 2 node có `automatic_failover`, EKS `1.36` với System Managed Node Group cố định (`2 × t3.medium`, `1`/AZ) và 2 App Managed Node Group tách theo từng AZ (`app-a` & `app-b`, mỗi nhóm `2..3 × t3.medium`, tổng cụm `6..8` node), tích hợp **Cluster Autoscaler (`v1.36.2`)** tự động mở rộng node kết hợp `NodeConfig maxPods: 110`.

```mermaid
flowchart LR
    classDef box fill:#f8f9fa,stroke:#333333,color:#111111;

    U["Người dùng / Client<br/>HTTP/HTTPS"] --> E["Lớp Edge & Mạng AWS<br/>WAFv2 -> ALB -> VPC 2-AZ"]
    E --> K["Nền tảng EKS & GitOps<br/>ArgoCD App-of-Apps<br/>LBC, ESO, Metrics Server, CA"]
    K --> A["5 Microservices v1.6.3<br/>ui, catalog, carts, checkout, orders<br/>PSS restricted + NetworkPolicy"]
    A --> D["AWS Managed Services<br/>RDS MySQL/PG, Valkey,<br/>DynamoDB, SQS + DLQ"]
    K --> O["Observability PLG<br/>Prometheus, Loki S3, Alloy"]

    class U,E,K,A,D,O box;
```

**Hình 1.1:** Phạm vi và luồng vận hành tổng quan của nền tảng. Lưu lượng người dùng đi qua lớp bảo vệ biên AWS WAFv2 và ALB để vào cụm EKS đặt tại Private App Subnets, nơi ArgoCD điều phối các thành phần nền tảng và 5 microservices. Toàn bộ dữ liệu nghiệp vụ được đẩy ra tầng AWS Managed Services nằm ở Isolated Data Subnets hoặc truy cập qua VPC Gateway Endpoint, tách biệt khỏi vòng đời pod.

---

## Chương 2: Cơ sở lý thuyết và lựa chọn công nghệ

Bảng dưới đây tổng hợp các quyết định kỹ thuật trọng tâm của nền tảng và lý do lựa chọn từng công nghệ cho kiến trúc đồ án.

| Nhóm bài toán | Phương án lựa chọn | Lý do lựa chọn cho đồ án |
| :--- | :--- | :--- |
| **Lưu trữ dữ liệu ứng dụng** | **AWS Managed Services** (RDS MySQL, RDS PG, Valkey, DynamoDB, SQS) | Giảm rủi ro mất dữ liệu khi thay thế node, tận dụng sao lưu tự động 7 ngày, PITR, mã hóa KMS và Multi-AZ failover do AWS quản lý thay vì tự vận hành StatefulSet trong cụm K8s. |
| **Hàng đợi thông điệp (`orders`)** | **Amazon SQS + DLQ** (`maxReceiveCount = 3`) | Trên kiến trúc 2 AZ, cụm RabbitMQ 3 broker không đạt cân bằng quorum khi mất 1 AZ; SQS mặc định Multi-AZ, serverless và được `orders` `v1.6.3` hỗ trợ gốc (`SqsMessagingConfig.java`). |
| **Cân bằng tải & WAF** | **AWS ALB** (`target-type: ip`) + **AWS WAFv2** | Giảm một lớp proxy trung gian trong cụm, đẩy thẳng lưu lượng tới Pod IP và gắn quy tắc WAFv2 trực tiếp ở lớp biên AWS. |
| **Mở rộng nút tính toán** | **App Managed Node Group tách AZ (`app-a`/`app-b`, `4..6 × t3.medium`) + Cluster Autoscaler `v1.36.2`** | Đảm bảo dự phòng tối thiểu `2` App node trên mỗi AZ (`app-a` / `app-b`), tự động scale-out tối đa `3` node/AZ (`8` node toàn cụm) bằng `Cluster Autoscaler v1.36.2` (`balance-similar-node-groups`, `least-waste`) trên Auto Scaling Group có sẵn mà không cần thêm quyền tạo fleet rời. Ở quy mô lớn hơn (Mục 6.3), có thể chuyển sang `Karpenter` (`m7g.xlarge` `4 vCPU / 16 GiB RAM`) để tối ưu gom pod qua EC2 Fleet. |
| **Danh tính Pod & Secret** | **IAM Node Role + IMDSv2 (`hop=2`)** / **EKS Pod Identity** (`04-eks/pod_identity.tf`) + **ESO** | EKS Access Entries (`API`) quản trị quyền truy cập cụm tập trung; ESO đồng bộ mật khẩu DB/Valkey từ AWS Secrets Manager; nhánh chạy thực tế dùng Node IAM Role qua IMDSv2 giới hạn `NetworkPolicy` cho `carts`/`orders` và sẵn sàng chuyển sang EKS Pod Identity (`169.254.170.23`). |
| **Quản trị IaC & CD** | **Terraform 6 tầng** (`use_lockfile = true`) + **ArgoCD App-of-Apps** | Cô lập bán kính ảnh hưởng khi chỉnh sửa từng tầng (mạng tách khỏi dữ liệu và EKS); Terraform `>= 1.10` dùng khóa S3 gốc nên bỏ được bảng DynamoDB lock table; ArgoCD tự phát hiện và hoàn nguyên drift. |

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
        OP["orders Pod (us-east-1a / 1b)<br/>RETAIL_ORDERS_MESSAGING_PROVIDER=sqs"] -->|HTTPS + KMS SSE| SQSM["Amazon SQS Queue<br/>retail-store-prod-orders-queue<br/>Sao lưu đa AZ tự động"]
        SQSM -->|"Lỗi xử lý > maxReceiveCount=3"| DLQ["Amazon SQS DLQ<br/>retail-store-prod-orders-dlq<br/>Lưu giữ 14 ngày"]
    end

    class B1,B2,B3,QFAIL bad;
    class OP,SQSM,DLQ good;
```

**Hình 2.1:** Đối chiếu bài toán Quorum 2-AZ giữa Amazon MQ RabbitMQ và Amazon SQS + DLQ. Việc chuyển sang Amazon SQS loại bỏ hoàn toàn nguy cơ mất quorum ở mô hình 2-AZ, đồng thời giảm chi phí vận hành 3 EC2 broker thường trực và tận dụng hỗ trợ gốc `SqsMessagingConfig` của dịch vụ `orders` phiên bản `v1.6.3`.

---

## Chương 3: Kiến trúc tổng thể và thiết kế ứng dụng microservices

### 3.1. Kiến trúc tổng thể hạ tầng AWS Cloud-Native (2 AZ)

Toàn bộ hạ tầng mạng và dịch vụ được triển khai đối xứng trên 2 Availability Zones tại `us-east-1` (`us-east-1a` và `us-east-1b`) theo tệp cấu hình duy nhất `iac/envs/prod.tfvars`. Lưu lượng bên ngoài chỉ được phép đi qua AWS WAFv2 và ALB đặt tại Public Subnets với giao thức HTTPS TLS 1.3, trong khi toàn bộ nút tính toán EKS nằm ở Private App Subnets và các cơ sở dữ liệu quan hệ/bộ nhớ đệm nằm cô lập hoàn toàn trong Isolated Data Subnets không có đường ra Internet.

```mermaid
flowchart TB
    classDef solid fill:#f8f9fa,stroke:#333333,color:#111111;

    Client["Người dùng / Client"] --> DNS["DNS ngoài (ClouDNS CNAME)<br/>app.retail-store-project.cloud-ip.cc<br/>+ ACM Certificate TLS 1.3"]
    DNS --> WAF["AWS WAFv2 WebACL (REGIONAL)<br/>Common + KnownBadInputs + SQLi + RateLimit 2000"]
    WAF --> ALB["Application Load Balancer<br/>internet-facing, target-type: ip<br/>HTTPS :443 (TLS 1.3) & HTTP :80 -> 443"]

    subgraph AWSM["AWS-Managed VPC (Control Plane)"]
        EKS_CP["Amazon EKS Control Plane v1.36<br/>API Server + Access Entries (API) + KMS Secrets"]
    end

    subgraph VPC["Customer VPC 10.0.0.0/16 (2 AZ us-east-1) | Dự phòng: 10.0.128.0/17"]
        subgraph Pub["Public Subnets: 10.0.0.0/20 (AZ-a) | 10.0.16.0/20 (AZ-b)"]
            ALB
            NAT1["NAT Gateway AZ-a + EIP"]
            NAT2["NAT Gateway AZ-b + EIP"]
        end

        subgraph Priv["Private App Subnets: 10.0.32.0/19 (AZ-a) | 10.0.64.0/19 (AZ-b)"]
            ENI["Cross-Account EKS ENIs<br/>kubelet :10250 & Control Plane traffic"]
            EKS_SYS["System Managed Node Group (2x t3.medium cố định, 1/AZ)<br/>Taint: CriticalAddonsOnly=true:NoSchedule<br/>Shared System Controllers: ArgoCD | LBC | ESO<br/>CoreDNS | Metrics Server | Cluster Autoscaler v1.36.2 | EBS CSI*"]
            EKS_APP["App Node Groups tách AZ: app-a (1a: 2..3) & app-b (1b: 2..3)<br/>t3.medium, NodeConfig maxPods: 110<br/>5 Microservices (0 PVC) + Toàn bộ PLG Stack (Prometheus 2x, Grafana stateless, Loki S3, Alloy)"]
        end

        subgraph Data["Isolated Data Subnets: 10.0.96.0/20 (AZ-a) | 10.0.112.0/20 (AZ-b) | Route: local only"]
            MySQL["RDS MySQL 8.0 Multi-AZ (:3306)<br/>db.t4g.small Primary + Standby"]
            PG["RDS PostgreSQL 16 Multi-AZ (:5432)<br/>db.t4g.small Primary + Standby"]
            Valkey["ElastiCache Valkey 7.2 Multi-AZ (:6379 TLS)<br/>2 nodes cache.t4g.small + automatic failover"]
        end

        GW["VPC Gateway Endpoints (Miễn phí)<br/>S3 + DynamoDB"]
        IF["VPC Interface Endpoints (SG :443)<br/>ecr.api, ecr.dkr, sts, secretsmanager, sqs"]
    end

    subgraph Reg["AWS Regional Managed Services (us-east-1)"]
        DDB["Amazon DynamoDB<br/>retail-store-prod-carts (PAY_PER_REQUEST + PITR)"]
        SQS["Amazon SQS + DLQ<br/>retail-store-prod-orders-queue (maxReceiveCount=3)"]
        S3L["Amazon S3 (Loki Logs Bucket)<br/>KMS SSE"]
        SM["AWS Secrets Manager + KMS<br/>(eks-kms & data-kms)"]
        CW["CloudWatch Logs (Riêng biệt PLG)<br/>Chỉ thu VPC Flow Logs (30d) + 5 EKS Control Plane Logs (30d)"]
    end

    EKS_CP <-->|"Private ENI :10250 / :443"| ENI
    EKS_CP --> CW
    ALB --> EKS_APP
    EKS_APP -->|3306| MySQL
    EKS_APP -->|5432| PG
    EKS_APP -->|6379 TLS| Valkey
    EKS_APP --> GW --> DDB
    EKS_APP --> GW --> S3L
    EKS_APP --> SQS
    EKS_APP --> IF
    EKS_SYS --> SM

    class Client,DNS,WAF,ALB,EKS_CP,ENI,NAT1,NAT2,EKS_SYS,EKS_APP,MySQL,PG,Valkey,GW,IF,DDB,SQS,S3L,SM,CW solid;
```

**Hình 3.1:** Kiến trúc tổng thể hạ tầng Production AWS Cloud-Native 2-AZ (`us-east-1`). EKS Control Plane (`1.36`) nằm trong AWS-Managed VPC kết nối qua cross-account ENIs vào Data Plane (`2` System + `4–6` App `t3.medium` tách `app-a`/`app-b`) trong VPC `10.0.0.0/16`, tách biệt CloudWatch Logs (Flow Logs + Control Plane Logs) với tầng PLG chạy trên App Node Groups (`app-a`/`app-b`, không đặt trên `system` node do taint `CriticalAddonsOnly=true:NoSchedule`). `*EBS CSI chỉ cấp 2 PVC gp3 (2 × 20Gi) cho 2 replica Prometheus phân tán 2 AZ; Grafana chạy stateless với RDS PostgreSQL, Loki dùng emptyDir + S3, và cả 5 microservices dùng 0 PVC`.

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
| `carts` | Java 21 (Spring Boot `3.5.16`)<br/>`retail-store-sample-cart:1.6.3` | `8080`<br/>Readiness: `/actuator/health/readiness`<br/>Liveness: `/actuator/health/liveness` | Amazon DynamoDB (`PAY_PER_REQUEST`, PITR, GSI `idx_global_customerId`) | `RETAIL_CART_PERSISTENCE_PROVIDER=dynamodb`, `RETAIL_CART_PERSISTENCE_DYNAMODB_TABLE_NAME=retail-store-prod-carts`, `RETAIL_CART_PERSISTENCE_DYNAMODB_CREATE_TABLE="false"`, `AWS_REGION=us-east-1` |
| `checkout` | Node.js / TypeScript<br/>`retail-store-sample-checkout:1.6.3` | `8080`<br/>Startup/Readiness/Liveness: `/health` | Amazon ElastiCache for Valkey `7.2` (TLS + `auth_token`) | `RETAIL_CHECKOUT_PERSISTENCE_PROVIDER=redis`, `RETAIL_CHECKOUT_PERSISTENCE_REDIS_URL=rediss://:<auth_token>@<host>:6379`, `RETAIL_CHECKOUT_ENDPOINTS_ORDERS=http://orders:80` |
| `orders` | Java 21 (Spring Boot `3.5.16`)<br/>`retail-store-sample-orders:1.6.3` | `8080`<br/>Readiness: `/actuator/health/readiness`<br/>Liveness: `/actuator/health/liveness` | Amazon RDS for PostgreSQL `16` + Amazon SQS (+ DLQ) | `RETAIL_ORDERS_PERSISTENCE_PROVIDER=postgres`, `RETAIL_ORDERS_PERSISTENCE_USERNAME`, `RETAIL_ORDERS_PERSISTENCE_PASSWORD`, `RETAIL_ORDERS_MESSAGING_PROVIDER=sqs`, `RETAIL_ORDERS_MESSAGING_SQS_TOPIC=retail-store-prod-orders-queue`, `AWS_REGION=us-east-1` |

Việc tách toàn bộ trạng thái bền vững ra khỏi cụm Kubernetes giải quyết ba vấn đề vận hành trực tiếp: (1) mọi Pod ứng dụng có thể bị tiêu hủy hoặc chuyển AZ trong quá trình scale-in/drain node mà không cần chờ tháo-gắn EBS PVC theo AZ (`ReadWriteOnce`), (2) loại bỏ nhu cầu cấu hình bộ nhớ đệm/sao chép dữ liệu thủ công cho MySQL và PostgreSQL, và (3) giảm tải CPU/RAM trên worker node để nhường tài nguyên cho quá trình mở rộng ngang qua HPA. Cần lưu ý chi tiết thực tế từ mã nguồn Go của `catalog` (`src/catalog/repository/repository.go`): chuỗi DSN được nối trực tiếp bằng `fmt.Sprintf` không qua URL-encoding, do đó mật khẩu MySQL trong `03-data` bắt buộc đặt `special = false` (24 ký tự chữ-số) để tránh lỗi xác thực `Error 1045`.

---

## Chương 4: Thiết kế và triển khai từng tầng nền tảng

### 4.1. Tầng Mạng (`iac/01-network`)

Tầng mạng tạo một VPC duy nhất (`10.0.0.0/16`) trải đều 2 AZ tại `us-east-1`, phân chia 6 subnet theo 3 mức tiếp xúc mạng và dành sẵn nửa không gian địa chỉ (`10.0.128.0/17`) cho mở rộng sau này. Mỗi AZ có một NAT Gateway và route table riêng (`single_nat_gateway = false`), kết hợp đầy đủ 2 Gateway Endpoints (`S3`, `DynamoDB`) và 5 Interface Endpoints (`enable_interface_endpoints = true`).

```mermaid
flowchart TB
    classDef net fill:#f8f9fa,stroke:#333333,color:#111111;

    IGW["Internet Gateway<br/>retail-store-prod-igw"]

    subgraph VPC["VPC 10.0.0.0/16 (Dự phòng: 10.0.128.0/17)"]
        subgraph AZ1["Availability Zone A (us-east-1a)"]
            PUB1["Public Subnet 10.0.0.0/20<br/>tag: kubernetes.io/role/elb=1"]
            NAT1["NAT Gateway 0 + EIP"]
            APP1["Private App Subnet 10.0.32.0/19<br/>tag: internal-elb=1"]
            DAT1["Isolated Data Subnet 10.0.96.0/20"]
        end
        subgraph AZ2["Availability Zone B (us-east-1b)"]
            PUB2["Public Subnet 10.0.16.0/20<br/>tag: kubernetes.io/role/elb=1"]
            NAT2["NAT Gateway 1 + EIP"]
            APP2["Private App Subnet 10.0.64.0/19<br/>tag: internal-elb=1"]
            DAT2["Isolated Data Subnet 10.0.112.0/20"]
        end

        RTP["rt-public<br/>0.0.0.0/0 -> IGW"]
        RTA1["rt-private-app-0<br/>0.0.0.0/0 -> NAT 0"]
        RTA2["rt-private-app-1<br/>0.0.0.0/0 -> NAT 1"]
        RTD["rt-isolated-data<br/>Chỉ tuyến local (Không IGW / Không NAT)"]

        VPCE_GW["Gateway Endpoints (Miễn phí)<br/>com.amazonaws.us-east-1.s3 & dynamodb"]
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

**Hình 4.1:** Quy hoạch VPC `10.0.0.0/16`, bảng định tuyến và VPC Endpoints trên 2 AZ (`us-east-1`). Nhờ tách riêng hai route table `rt-private-app-0` và `rt-private-app-1`, lưu lượng ra ngoài của mỗi AZ đi thẳng qua NAT Gateway đặt tại chính AZ đó, không phụ thuộc chéo AZ. Các Gateway Endpoint cho S3 và DynamoDB gắn trực tiếp vào route table nên không phát sinh phí xử lý theo giờ.

### 4.2. Tầng Bảo mật biên, KMS và Quản lý danh tính/Secret (`iac/02-security-edge`, ESO)

Tầng bảo mật áp dụng nguyên tắc phòng thủ theo chiều sâu từ ngoài biên vào tận tiến trình bên trong container, kết hợp mã hóa bằng hai khóa KMS xoay vòng tự động hằng năm (`eks` cho envelope encryption Kubernetes Secrets và `data` cho RDS, Valkey, DynamoDB, SQS, S3, Secrets Manager). Tại biên ALB, `iac/02-security-edge` tách biến `certificate_arn` và `create_route53_zone` (`false` khi dùng DNS ngoài ClouDNS, hoặc `true` nếu tự quản lý Hosted Zone) để xuất `acm_validation_records` xác thực ACM DNS validation; Ingress `ui` cấu hình chuyển hướng HTTP `:80` sang HTTPS `:443` với `ELBSecurityPolicy-TLS13-1-2-2021-06`, còn ArgoCD và Grafana giữ `ClusterIP` truy cập qua `kubectl port-forward`.

Ở lớp ứng dụng, thông tin kết nối DB/Valkey đồng bộ từ AWS Secrets Manager qua ESO. Quyền gọi dịch vụ AWS hỗ trợ song song hai chế độ trong mã nguồn: nhánh chạy thực tế dùng **IAM Node Role + IMDSv2 (`HttpPutResponseHopLimit = 2`)** kèm `06-network-policies.yaml` chặn toàn bộ kết nối mặc định (`default-deny-all`) và chỉ mở cổng `:80` tới `169.254.169.254/32` riêng cho hai pod cần gọi DynamoDB/SQS (`carts`, `orders`); đồng thời nhánh **EKS Pod Identity** (`pods.eks.amazonaws.com` qua `169.254.170.23:80`, `HttpPutResponseHopLimit = 1`) đã được viết đầy đủ trong `04-eks/pod_identity.tf` để khóa IMDS khi bật IAM role chuyên biệt theo ServiceAccount.

```mermaid
flowchart LR
    classDef sec fill:#f8f9fa,stroke:#333333,color:#111111;
    classDef opt fill:#ffffff,stroke:#666666,stroke-dasharray: 5 5,color:#111111;

    subgraph Edge["1. Phòng thủ lưu lượng mạng (Defense in Depth)"]
        direction LR
        C["Client"] --> WAF["AWS WAFv2<br/>Common + KnownBadInputs<br/>+ SQLi + RateLimit 2000"]
        WAF --> ALB["ALB SG: HTTP :80 -> HTTPS :443<br/>TLS 1.3 (ACM DNS CNAME Validation)"]
        ALB --> NP["VPC CNI NetworkPolicy<br/>default-deny-all + PSS restricted"]
        NP --> DBSG["Data SGs (:3306, :5432, :6379)<br/>Chỉ mở từ Private App CIDRs"]
    end

    subgraph Secret["2. Luồng đồng bộ Secret (ESO)"]
        direction LR
        SM["AWS Secrets Manager<br/>(Mã hóa KMS data)"] --> ESO["External Secrets Operator<br/>ClusterSecretStore: aws-secrets-manager"]
        ESO -->|"Tạo K8s Secret<br/>(Envelope KMS eks)"| K8SSEC["catalog-db-secret<br/>orders-db-secret<br/>checkout-valkey-secret<br/>grafana-db-secret"]
        K8SSEC -->|"envFrom secretRef"| PODS["catalog, orders, checkout, grafana"]
    end

    subgraph IAM["3. Luồng IAM (Node Role thực tế vs Pod Identity tùy chọn)"]
        direction LR
        SA1["carts, orders, loki"] -->|"Chế độ chạy thực tế:<br/>IMDSv2 hop=2 (169.254.169.254:80)"| NODE["EC2 Node IAM Role -> STS"]
        SA1 -.->|"Chế độ chuẩn (04-eks/pod_identity.tf):<br/>169.254.170.23:80 (khóa IMDS)"| PIA["EKS Pod Identity Agent<br/>pods.eks.amazonaws.com -> STS"]
    end

    class C,WAF,ALB,NP,DBSG,SM,ESO,K8SSEC,PODS,SA1,NODE sec;
    class PIA opt;
```

**Hình 4.2:** Mô hình phòng thủ nhiều lớp (Defense in Depth), HTTPS TLS 1.3 ACM, luồng Secret ESO và hai cơ chế cấp quyền IAM. Đối với `checkout-valkey-secret`, `ExternalSecret` ghép chuỗi `rediss://:{{ .auth_token }}@{{ .host }}:{{ .port }}` trực tiếp trước khi nạp vào pod `checkout`; đối với `grafana-db-secret`, `grafana-external-secret.yaml` đồng bộ từ secret `retail-store-prod/grafana/db` vào namespace `monitoring` (khởi tạo sẵn qua `00-monitoring-namespace.yaml`) kèm định dạng `GF_DATABASE_HOST={{ .host }}:{{ .port }}`. Quy tắc egress IMDS trong `NetworkPolicy` chỉ cấp cho `carts` và `orders`, không mở cho `ui`, `catalog` hay `checkout`.

### 4.3. Tầng Dữ liệu và Nhắn tin (`iac/03-data`)

Tầng dữ liệu triển khai 5 thành phần lưu trữ tách biệt hoàn toàn theo từng microservice, đặt các cơ sở dữ liệu có cổng mạng riêng vào Isolated Data Subnets và sinh 4 mật khẩu ngẫu nhiên 24–32 ký tự bằng `random_password` lưu tại Secrets Manager (`catalog/db`, `orders/db`, `checkout/valkey` và `grafana/db`). Ở cấu hình `prod.tfvars`, RDS MySQL, RDS PostgreSQL và ElastiCache Valkey đều bật Multi-AZ kèm dự phòng tự động. Riêng instance Multi-AZ RDS PostgreSQL `16` (`orders`) vừa phục vụ schema nghiệp vụ của dịch vụ `orders`, vừa chứa database và role riêng (`grafana`, bắt buộc `sslmode=require`) cho Grafana để tách trạng thái bảng điều khiển ra khỏi ổ EBS cục bộ; điểm đánh đổi có chủ đích là trạng thái Grafana sẽ phụ thuộc thêm vào tính sẵn sàng của cụm RDS `orders`.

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

Cụm Amazon EKS phiên bản `1.36` bật đầy đủ 5 luồng Control Plane Logs (`api`, `audit`, `authenticator`, `controllerManager`, `scheduler`), sử dụng cơ chế xác thực `API` (EKS Access Entries), và cài 5 Core Add-ons (`vpc-cni` bật `ENABLE_PREFIX_DELEGATION = "true"`, `coredns` 2 replicas phân tán 2 AZ, `kube-proxy`, `aws-ebs-csi-driver`, `eks-pod-identity-agent`).

Ở tầng tự động mở rộng, nền tảng phân tách rõ hai lớp độc lập:
- **Co giãn cấp Pod (HPA + PDB):** Tất cả **5/5 microservices** (`ui`, `catalog`, `carts`, `checkout`, `orders`) đều cấu hình `HorizontalPodAutoscaler` (`minReplicas: 2`, `maxReplicas: 6`, ngưỡng `CPU 70%`, tổng số pod ứng dụng dao động `10`–`30` pods) kết hợp `PodDisruptionBudget` (`minAvailable: 1`) và `topologySpreadConstraints` theo `topology.kubernetes.io/zone` (`maxSkew: 1`).
- **Co giãn cấp Node (Per-AZ App Node Groups + Cluster Autoscaler):** System Managed Node Group cố định ở `2 × t3.medium` (`min=2, desired=2, max=2`, `1`/AZ, taint `CriticalAddonsOnly=true:NoSchedule`); trong Terraform không khai báo block tag auto-discovery riêng và khóa chặt `min=2, max=2` nên `Cluster Autoscaler` không mở rộng nhóm System (dù dịch vụ AWS EKS tự động gắn tag mặc định lên ASG của managed node group). Tầng App được tách thành **2 Managed Node Group độc lập theo từng AZ (`app-a` tại `us-east-1a` và `app-b` tại `us-east-1b`)**, mỗi nhóm cấu hình `t3.medium` (`min=2, desired=2, max=3` kèm `lifecycle.ignore_changes = [scaling_config[0].desired_size]`, gắn tag `k8s.io/cluster-autoscaler/enabled=true` & `owned`), cho tổng cụm dao động `6–8` EC2 (`2` System + `4–6` App); đồng thời bổ sung `NodeConfig maxPods: 110` trong `user_data` MIME multipart của App Launch Template và triển khai **Cluster Autoscaler `v1.36.2`** (Helm chart `9.61.0` ở `sync-wave: 1`, `balance-similar-node-groups: true`, `expander: least-waste`, `scale-down-utilization-threshold: "0.5"`, `scale-down-unneeded-time: 3m` — có ghi chú mức khuyến nghị `10m` khi chạy dài hạn).

```mermaid
flowchart TB
    classDef node fill:#f8f9fa,stroke:#333333,color:#111111;

    subgraph AWSM["AWS-Managed VPC"]
        CP["EKS Control Plane v1.36<br/>Access Entries (API) | 5 Control Plane Logs | KMS Secrets"]
    end

    ENI["Cross-Account ENIs (kubelet :10250 & API Endpoint)"]

    subgraph SYS["System Managed Node Group (2x t3.medium cố định: min=2, max=2, 1/AZ)<br/>Taint: CriticalAddonsOnly=true:NoSchedule | LaunchTemplate IMDS hop=2"]
        S1["Shared System Controllers:<br/>ArgoCD | LBC | ESO | CoreDNS | Metrics Server | Cluster Autoscaler v1.36.2 | EBS CSI*"]
    end

    subgraph APP["App Managed Node Groups tách AZ (NodeConfig maxPods: 110 | lifecycle ignore_changes)"]
        APPA["app-a (us-east-1a): 2..3x t3.medium<br/>workload=app | CA auto-discovery tags"]
        APPB["app-b (us-east-1b): 2..3x t3.medium<br/>workload=app | CA auto-discovery tags"]
    end

    HA["Cơ chế HA cấp Workload (Cả 5 microservices: 0 PVC, hoàn toàn stateless)<br/>HPA (5/5 services): minReplicas=2, maxReplicas=6 (CPU 70% => 10..30 pods)<br/>PDB: minAvailable=1 | TopologySpread: zone (maxSkew=1, ScheduleAnyway)<br/>Probes: startupProbe + readinessProbe + livenessProbe"]

    CP <--> ENI
    ENI --> SYS
    ENI --> APP
    S1 -->|"Scale 2..3 nodes/AZ<br/>(6..8 tổng cụm)"| APPA & APPB
    APP --> HA

    class CP,ENI,SYS,S1,APPA,APPB,HA node;
```

**Hình 4.4:** Phân tách AWS-Managed Control Plane, Data Plane (`System 2x t3.medium` cố định / `app-a` & `app-b` `2..3x t3.medium` kèm `Cluster Autoscaler v1.36.2`) và cơ chế HA cấp Pod. Nhãn taint `CriticalAddonsOnly=true:NoSchedule` bảo vệ **Shared System Controllers** khỏi workload ứng dụng và giám sát (toàn bộ stack PLG chạy trên `app-a`/`app-b`; `*EBS CSI chỉ cấp 2 PVC gp3 20Gi cho 2 replica Prometheus phân tán 2 AZ — cả 5 microservices, Grafana và Loki đều dùng 0 PVC`). Toàn bộ 5 microservices đều gắn HPA `2..6`, còn `Cluster Autoscaler` xử lý tình huống pod `Pending` khi thiếu tài nguyên node.

### 4.5. Cấu trúc IaC 6 tầng và Bàn giao GitOps ArgoCD (`iac/00`–`05`, `gitops/bootstrap/`)

Mã nguồn Terraform tách thành 6 lớp theo thứ tự triển khai từ dưới lên trên; mỗi lớp đọc thông số đầu ra của lớp trước qua `terraform_remote_state` trên S3 và không giữ file `.tfstate` ở thư mục gốc. Lớp `05-platform-addons` cài đặt Helm chart `argo-cd` (`7.7.16`) và `argocd-apps` (`2.0.2`) để tạo Root Application `platform-bootstrap`, từ đó ArgoCD triển khai tuần tự theo trường `argocd.argoproj.io/sync-wave`.

```mermaid
flowchart LR
    classDef tf fill:#f8f9fa,stroke:#333333,color:#111111;
    classDef git fill:#ffffff,stroke:#333333,color:#111111;

    subgraph TF["Terraform Layers (Backend: S3 State)"]
        L0["00-bootstrap<br/>S3 State Bucket"] --> L1["01-network<br/>VPC + 2 NAT + 5 IF Endpoints"]
        L1 --> L2["02-security-edge<br/>KMS + WAFv2 + ACM TLS 1.3"]
        L2 --> L3["03-data<br/>RDS Multi-AZ + Valkey + DDB + SQS"]
        L3 --> L4["04-eks<br/>EKS 1.36 + System/app-a/app-b + maxPods 110"]
        L4 --> L5["05-platform-addons<br/>gp3 SC + ArgoCD 7.7.16"]
    end

    L5 --> ROOT["ArgoCD Root App<br/>platform-bootstrap<br/>path: gitops/bootstrap"]

    subgraph W1["sync-wave: 1 (Add-ons lõi)"]
        A1["aws-load-balancer-controller (1.11.0)"]
        A2["external-secrets (0.12.1)"]
        A3["metrics-server (3.12.2)"]
        A5["cluster-autoscaler (9.61.0 / v1.36.2)"]
    end

    subgraph W2["sync-wave: 2 (Cấu hình & PLG Observability)"]
        B1["infrastructure-configs<br/>(NS monitoring, ClusterSecretStore, Grafana Secret)"]
        B2["observability-prometheus<br/>(kube-prometheus-stack 67.4.0)"]
        B3["observability-loki<br/>(grafana-community/loki 22.6.0)"]
        B4["observability-alloy<br/>(grafana/alloy 1.17.0)"]
    end

    subgraph W3["sync-wave: 3 (Ứng dụng)"]
        C1["retail-store<br/>(gitops/apps/retail-store)"]
    end

    ROOT --> W1 --> W2 --> W3

    class L0,L1,L2,L3,L4,L5 tf;
    class ROOT,A1,A2,A3,A5,B1,B2,B3,B4,C1 git;
```

**Hình 4.5:** Chuỗi phụ thuộc Terraform 6 tầng và thứ tự `sync-wave` trong ArgoCD App-of-Apps. Việc phân wave đảm bảo `aws-load-balancer-controller`, `external-secrets` (cài CRD), `metrics-server` và `cluster-autoscaler` ở wave `1` chạy ổn định trước khi `ClusterSecretStore` và cụm PLG (`observability-prometheus`, `observability-loki`, `observability-alloy`) khởi tạo ở wave `2`, tiếp đến 5 microservices đồng bộ ở wave `3`.

### 4.6. CI/CD, Observability (PLG) và Tự động hóa vận hành

Quy trình kiểm tra liên tục khai báo tại [`.github/workflows/ci.yml`](.github/workflows/ci.yml) chạy tự động trên mỗi lần `push` hoặc `pull_request` vào nhánh `main` (chỉ yêu cầu quyền tối thiểu `contents: read`, bỏ qua các thay đổi thuần tài liệu `**/*.md` và bật `concurrency` hủy phiên cũ khi có commit mới). Pipeline kết hợp `terraform fmt/validate` cả 6 lớp (với `.terraform.lock.hcl` khóa đa nền tảng `linux_amd64` + `windows_amd64`), `kubectl kustomize` + `kubeconform` (`v0.6.7`, `-strict`) cho `gitops/bootstrap`, `gitops/infrastructure`, `gitops/apps/retail-store`, `helm template` kiểm chứng lược đồ trực tiếp từ `valuesObject` trong `app-loki.yaml`, `app-alloy.yaml` và `app-cluster-autoscaler.yaml`, cùng `trivy config` (`aquasecurity/trivy-action@v0.35.0`, `--severity HIGH,CRITICAL --exit-code 1` kèm `.trivyignore` ghi rõ ngoại lệ `AWS-0040`/`AWS-0041` trên EKS Public API endpoint).

```mermaid
flowchart LR
    classDef ci fill:#f8f9fa,stroke:#333333,color:#111111;
    classDef cd fill:#ffffff,stroke:#333333,color:#111111;

    Dev["Kỹ sư Push / PR -> GitHub main<br/>(paths-ignore: **/*.md | concurrency)"] --> J1["Job: terraform-validate<br/>TF 1.16.4: fmt -check -recursive<br/>init -backend=false + validate (6 layers)"]
    Dev --> J2["Job: gitops-and-security-validate<br/>kustomize + kubeconform v0.6.7 -strict<br/>helm template (Loki/Alloy/CA) + trivy"]

    J1 & J2 --> Repo["GitHub Repository (main)<br/>Single Source of Truth"]
    Repo -->|"Poll / Refresh"| Argo["ArgoCD Controller<br/>automated: prune=true, selfHeal=true"]
    Argo -->|"So sánh & Đồng bộ"| Cluster["EKS Cluster<br/>Phát hiện drift -> Tự hoàn nguyên"]

    class Dev,J1,J2 ci;
    class Repo,Argo,Cluster cd;
```

**Hình 4.6:** Quy trình kiểm tra tĩnh CI (`.github/workflows/ci.yml`) và vòng lặp đồng bộ GitOps. Nếu có thao tác chỉnh sửa trực tiếp tài nguyên Kubernetes bằng tay trên cụm gây sai lệch (drift) so với nhánh `main`, chính sách `selfHeal: true` của ArgoCD tự động đưa trạng thái cụm quay về đúng manifest trong Git.

Về giám sát vận hành, kiến trúc sử dụng trọn bộ **PLG (Prometheus – Loki – Grafana)** ngay trong `gitops/bootstrap/`, chạy hoàn toàn trên **App Node Groups** (`app-a`/`app-b`, không đặt trên `system` node do taint `CriticalAddonsOnly=true:NoSchedule`) và được thiết kế chịu lỗi mất 1 AZ:
- **Prometheus (`kube-prometheus-stack 67.4.0`):** Cấu hình `replicas: 2` kết hợp `podAntiAffinity: "hard"` theo khóa `topology.kubernetes.io/zone` để ép mỗi pod nằm trên một AZ khác nhau (`us-east-1a` và `us-east-1b`), gắn `2 × 20Gi` EBS `gp3` độc lập, `retention: 7d`, `retentionSize: 15GB`, `requests: 150m CPU / 512Mi RAM` và `limits: 500m CPU / 1Gi RAM`.
- **Grafana (`ClusterIP`):** Cấu hình phi trạng thái (`persistence.enabled: false`, dùng `emptyDir` cho thư mục tạm), kết nối tới database và user riêng `grafana` trên **Multi-AZ RDS PostgreSQL `orders`** (`ssl_mode: require`) thông qua `envFromSecret: grafana-db-secret` (đồng bộ từ Secrets Manager bằng ESO `grafana-external-secret.yaml`), nạp sẵn 3 datasource (`Prometheus`, `Loki` trỏ `http://observability-loki.monitoring.svc.cluster.local:3100`, `Alertmanager`) và 28 dashboard. Đánh đổi: trạng thái Grafana phụ thuộc thêm vào cụm RDS `orders`.
- **Loki (`grafana-community/loki 22.6.0` / Loki `3.7.11`) & Grafana Alloy (`1.17.0`):** `app-loki.yaml` chạy `SingleBinary` (`TSDB v13`, `replicas: 1`) đẩy chunk và index dài hạn lên Amazon S3 qua VPC Gateway Endpoint, đồng thời cấu hình `singleBinary.persistence.enabled: false` + `dataVolumeParameters.emptyDir.sizeLimit: 2Gi` gắn `/var/loki` để không bị ghim cứng vào một AZ (đánh đổi: nếu AZ/pod chứa Loki sập đột ngột trước khi kịp flush lên S3, có thể mất một đoạn log đệm ngắn). `app-alloy.yaml` triển khai `Grafana Alloy` (thay thế Promtail đã EOL từ 02/03/2026) dạng `DaemonSet` (gắn `emptyDir` cho `/tmp` kèm `readOnlyRootFilesystem: true`) thu thập log container qua Kubernetes API với RBAC tối thiểu (`pods`, `pods/log`, `namespaces`). **`Alertmanager`** chạy `1` replica kèm `emptyDir` (không dùng PVC).

```mermaid
flowchart LR
    classDef active fill:#f8f9fa,stroke:#333333,color:#111111;

    subgraph Targets["Nguồn dữ liệu trong cụm EKS"]
        Pods["5 Microservices (/actuator/prometheus)<br/>& System Pods"]
        Nodes["Worker Nodes (node-exporter)<br/>& K8s API (kube-state-metrics, pods/log)"]
    end

    subgraph Deployed["PLG Stack trên App Node Groups app-a/app-b (sync-wave: 2)"]
        Prom["Prometheus 2 replicas (1/AZ)<br/>podAntiAffinity hard | 2x 20Gi gp3 | limits 500m/1Gi"]
        AM["Alertmanager (1 replica, emptyDir)<br/>Xử lý cảnh báo"]
        Alloy["Grafana Alloy (1.17.0 DaemonSet)<br/>Minimal RBAC + /tmp emptyDir"]
        Loki["observability-loki (22.6.0 / 3.7.11)<br/>SingleBinary TSDB v13 + emptyDir 2Gi (/var/loki)"]
        S3["Amazon S3 Loki Bucket<br/>(Gateway VPCE + KMS SSE)"]
        RDS_G["Multi-AZ RDS PostgreSQL orders<br/>db: grafana (ssl_mode: require)"]
        Graf["Grafana (ClusterIP, Stateless emptyDir)<br/>grafana-db-secret (ESO) | Prom + Loki"]
        Prom --> AM
        Prom --> Graf
        Alloy -->|"Push :3100<br/>observability-loki"| Loki
        Loki --> S3
        Loki -->|"Query :3100"| Graf
        Graf <-->|"TCP :5432 TLS"| RDS_G
    end

    Pods & Nodes -->|"Scrape Metrics"| Prom
    Pods -->|"K8s API pods/log"| Alloy

    class Pods,Nodes,Prom,AM,Alloy,Loki,S3,RDS_G,Graf active;
```

**Hình 4.7:** Kiến trúc thu thập dữ liệu quan sát **PLG (`Prometheus + Loki S3 + Grafana Alloy`)** chịu lỗi 1 AZ trên App Node Groups (`app-a`/`app-b`). Prometheus chạy `2` replica trên 2 AZ (`2 × 20Gi gp3`), Grafana lưu trạng thái trên Multi-AZ RDS PostgreSQL (`grafana`), còn log thu qua Grafana Alloy → Loki (`emptyDir 2Gi`) → Amazon S3 (Gateway Endpoint miễn phí), tách biệt hoàn toàn với CloudWatch Logs (chỉ thu VPC Flow Logs và EKS Control Plane Logs).

---

## Chương 5: Chi phí vận hành và lưu ý triển khai

### 5.1. Phân tích chi phí vận hành (FinOps `prod.tfvars` tại `us-east-1`)

Các con số dưới đây là **ước tính tham khảo** cho 730 giờ chạy liên tục mỗi tháng dựa trên đơn giá AWS tại vùng `us-east-1` (`prod.tfvars`), chưa tính biến động Data Transfer Out theo tải thực tế. Khi triển khai theo phiên ngắn và hủy hạ tầng theo thứ tự chuẩn (xóa Ingress, gỡ PVC `monitoring`, làm rỗng S3 bucket Loki trước khi chạy `terraform destroy` ngược `05` → `01`), chi phí thực tế chỉ tính theo số giờ vận hành (~**\$0.85 – \$1.00/giờ** ở mức cơ sở `6` node).

| Thành phần hạ tầng | Thông số cấu hình (`us-east-1`, `prod.tfvars`) | Ước tính 24/7 (/tháng) |
| :--- | :--- | :--- |
| EKS Control Plane | 1 cluster (`1.36`) | ~\$73 |
| NAT Gateway | 2 NAT GW độc lập trên 2 AZ (`single_nat_gateway=false`) | ~\$65 |
| VPC Interface Endpoints | 5 endpoints (`ecr.api`, `ecr.dkr`, `sts`, `secretsmanager`, `sqs`) × 2 AZ | ~\$73 |
| Worker Nodes (System + App) | `6 × t3.medium` cơ sở (`2` System + `4` App qua `app-a`/`app-b`; mỗi node `t3.medium` tăng thêm khi scale ~\$30/tháng, tối đa `8` nodes) | ~\$180 *(cơ sở `6` node)* |
| RDS MySQL + RDS PostgreSQL | 2 × `db.t4g.small` Multi-AZ | ~\$96 |
| ElastiCache for Valkey | 2 × `cache.t4g.small` Multi-AZ (`automatic_failover=true`) | ~\$46 |
| EBS `gp3` + S3 Loki | 40 GiB EBS `gp3` (2 × 20Gi cho 2 replica Prometheus; ~\$3.20 ở đơn giá `\$0.08/GB-tháng`) + S3 bucket | ~\$5–\$8 |
| ALB + WAFv2 + SQS + DynamoDB + Secrets Manager + CloudWatch Logs | 4 secrets Secrets Manager (`catalog/db`, `orders/db`, `checkout/valkey`, `grafana/db`: ~\$1.60) + Flow/Control Plane Logs (30d) + ACM (`\$0`) | ~\$30–\$45 |
| **Tổng ước tính (nếu chạy 24/7 ở mức `6` node)** | *(đã bao gồm `EBS gp3 40Gi` ~\$3.20/tháng và `4` secrets Secrets Manager ~\$1.60/tháng)* | **~\$569 – \$587 / tháng** |

Bảng trên tách rạch ròi ba kênh lưu trữ dữ liệu vận hành: (1) **AWS CloudWatch Logs** chỉ thu VPC Flow Logs và 5 luồng EKS Control Plane Logs bên ngoài cụm; (2) **Amazon EBS `gp3`** gắn 2 PVC độc lập theo 2 AZ (`2 × 20Gi`) phục vụ TSDB cục bộ của 2 replica Prometheus (trong khi Grafana dùng `emptyDir` kết nối RDS PostgreSQL `orders`, còn Loki dùng `emptyDir` `2Gi` kết nối S3); (3) **Amazon S3 (`retail-store-prod-loki-logs-<ACCOUNT_ID>`)** lưu trữ chunk/index log ứng dụng từ Grafana Alloy qua S3 Gateway VPC Endpoint miễn phí.

### 5.2. Lưu ý cấu hình và xử lý sự cố kỹ thuật khi triển khai

Bảng dưới đây tổng hợp các điểm kỹ thuật quan trọng cần lưu ý trong quá trình chuẩn hóa mã nguồn IaC, manifest GitOps và CI/CD:

| STT | Hạng mục kỹ thuật | Nguyên nhân & Chi tiết cấu hình | Giải pháp áp dụng trong mã nguồn |
| :--- | :--- | :--- | :--- |
| 1 | `Grafana Alloy` (`readOnlyRootFilesystem: true`) & tên Service Loki | Container Alloy cần ghi trạng thái cục bộ vào `/tmp/alloy`, đồng thời ArgoCD Application `observability-loki` tạo Kubernetes Service tên `observability-loki` (không phải `loki`) | Gắn `controller.volumes.extra` (`emptyDir: {}`) + `alloy.mounts.extra` (`/tmp`) trong `app-alloy.yaml`, và trỏ đồng nhất URL đẩy/truy vấn về `http://observability-loki.monitoring.svc.cluster.local:3100`. |
| 2 | ArgoCD `7.7.16` (`v2.13.3`) so sánh schema Kubernetes `1.36` | Kubernetes `1.36` bổ sung `.status.terminatingReplicas` trên `Deployment`, gây lỗi structured-merge diff (`ComparisonError`) khi ArgoCD `v2.13.3` dùng schema nội bộ để so sánh | Bật `ServerSideDiff=true` trong `syncOptions` kèm annotation `argocd.argoproj.io/compare-options: ServerSideDiff=true` trên `app-observability.yaml` / `app-loki.yaml` để so sánh trực tiếp qua dry-run API server `1.36` (hoặc nâng cấp ArgoCD lên `2.14+/3.x` ở giai đoạn tiếp theo). |
| 3 | Phân biệt lưu trữ AZ-local (`gp3`) với workload ứng dụng | Prometheus (`2 × 20Gi` trên 2 AZ nhờ `podAntiAffinity: hard`), Grafana (`emptyDir` + RDS PG), Loki (`emptyDir 2Gi` + S3), và 5 microservices `retail-store` (`0 PVC`) | Tách toàn bộ dữ liệu ứng dụng lẫn trạng thái Grafana/Loki ra dịch vụ AWS Managed để mọi pod ứng dụng, Grafana và Loki đều tự chuyển AZ không cần gắn lại EBS PVC. |
| 4 | Chuỗi DSN MySQL của `catalog` (Go) | Mã nguồn `src/catalog/repository/repository.go` (`v1.6.3`) nối mật khẩu bằng `fmt.Sprintf` không URL-encode | Đặt `special = false` (`24` ký tự chữ-số) cho `random_password.catalog_db` trong `iac/03-data/main.tf` và bật `apply_immediately = true`. |
| 5 | Bổ sung quy tắc WAFv2 & `metrics-server` cho HPA | Bộ rule mặc định chưa bao phủ đầy đủ SQL Injection; cụm EKS cần `metrics-server` để HPA đọc `% CPU` | Bổ sung `AWSManagedRulesSQLiRuleSet` (`priority 25`) trong `02-security-edge/main.tf` và triển khai `app-metrics-server.yaml` (`3.12.2`) tại `sync-wave: 1`. |
| 6 | Đồng bộ `.terraform.lock.hcl` & Trivy trên GitHub Actions CI | Runner `ubuntu-latest` cần đủ hash `zh:` đa nền tảng trong `.terraform.lock.hcl` và phiên bản action `aquasecurity/trivy-action@v0.35.0` | Khóa đủ hash `linux_amd64` + `windows_amd64` cho toàn bộ 6 tầng, cấu hình `.trivyignore` ghi rõ lý do cho 2 ngoại lệ có chủ đích `AWS-0040`/`AWS-0041`. |
| 7 | Chứng chỉ webhook AWS Load Balancer Controller khi bootstrap ArgoCD | Khi cài LBC `v2.11.0` bằng ArgoCD không kèm `cert-manager`, `helm template` tái sinh self-signed TLS secret khiến pod LBC đang chạy tạm lệch `caBundle` của webhook | Khởi động lại deployment `aws-load-balancer-controller` một lần sau lần sync ArgoCD đầu tiên để pod nạp chứng chỉ TLS mới nhất từ Secret. |
| 8 | Chuyển đổi Loki/Grafana từ PVC sang `emptyDir` dưới `ServerSideDiff=true` | Trên cụm đang chạy, `StatefulSet.spec.volumeClaimTemplates` của Loki là bất biến và SSA `ServerSideDiff` báo `ComparisonError` khi volume `storage` trên Deployment Grafana đổi kiểu từ `persistentVolumeClaim` sang `emptyDir` | Xóa `sts/observability-loki` và `deploy/observability-prometheus-grafana` một lần sau khi ArgoCD đã nạp commit mới để tái tạo workload sạch theo spec `emptyDir`. |

---

## Chương 6: Kết luận và hướng phát triển

### 6.1. Đối chiếu kết quả đạt được với mục tiêu đề ra
- **Mục tiêu 1 (IaC Production 2-AZ đồng nhất):** Hoàn thành 6 lớp Terraform chuẩn hóa qua `iac/envs/prod.tfvars` (`us-east-1`, hỗ trợ chuyển `ap-southeast-1`), dùng placeholder cho tài nguyên phụ thuộc từng lần deploy (VPC ID, ACM/WAF ARN, Account ID) và khóa `.terraform.lock.hcl` đa nền tảng cho CI.
- **Mục tiêu 2 (Ứng dụng phi trạng thái & bảo mật đa tầng):** Đóng gói trọn bộ **5/5 microservices** `retail-store-sample-app` (`v1.6.3`) với `HPA` (`min: 2, max: 6` cho cả 5 service), `PDB` (`minAvailable: 1`), `TopologySpread`, `PSS restricted`, `NetworkPolicy`, HTTPS TLS 1.3 (ACM + ClouDNS CNAME) và AWS WAFv2 (`Common`, `KnownBadInputs`, `SQLi`, `RateLimit 2000`).
- **Mục tiêu 3 (GitOps & PLG Observability):** Thiết lập ArgoCD App-of-Apps điều phối `aws-load-balancer-controller` (`1.11.0`), `external-secrets` (`0.12.1`), `metrics-server` (`3.12.2`), `cluster-autoscaler` (`9.61.0` / `v1.36.2`) trên cụm tách AZ `app-a`/`app-b` (`NodeConfig maxPods: 110`), cùng stack PLG chịu lỗi 1 AZ trên App Node Groups (`kube-prometheus-stack 67.4.0` với `2` replica Prometheus phân tán 2 AZ và Grafana stateless qua RDS PostgreSQL, `grafana-community/loki 22.6.0` S3 + `emptyDir`, `grafana/alloy 1.17.0`).
- **Mục tiêu 4 (Tách dữ liệu Managed & Vận hành sạch):** Thiết kế đồng bộ 5 AWS Managed Services (`RDS MySQL 8.0` & `PostgreSQL 16` Multi-AZ, `ElastiCache Valkey 7.2` 2-AZ TLS, `DynamoDB PAY_PER_REQUEST`, `SQS + DLQ`) kết hợp pipeline CI tự động kiểm tra IaC/GitOps và quy trình dọn dẹp hạ tầng theo thứ tự chuẩn.

### 6.2. Hạn chế và đánh đổi kiến trúc hiện tại
1. **Đánh đổi tính nhất quán metric và thành phần đơn lẻ trong tầng PLG:** Sau khi tách Grafana sang Multi-AZ RDS PostgreSQL (`emptyDir`), chuyển Loki sang `emptyDir` (`2Gi`) + S3 và nhân bản Prometheus lên `2` replica trên 2 AZ (`2 × 20Gi gp3`), tầng giám sát vẫn còn ba đánh đổi chính: (a) **`Alertmanager`** chỉ chạy `1` replica (dùng `emptyDir`, không có PVC); (b) hai pod Prometheus scrape độc lập mà chưa có lớp deduplicate/truy vấn hợp nhất, nên ngay sau khi một AZ phục hồi và pod mới lên lại, biểu đồ Grafana có thể lệch nhẹ độ dài lịch sử giữa hai pod tùy theo endpoint nhận truy vấn; và (c) Grafana dùng chung instance RDS PostgreSQL `orders` còn Loki `emptyDir` có thể mất một đoạn log đệm ngắn chưa kịp flush lên S3 nếu pod/AZ sập đột ngột.
2. **Biên độ RAM trên `2` App node còn lại khi mất 1 AZ:** Ở cấu hình cơ sở `4` App node `t3.medium` (`app-a`: 2, `app-b`: 2), toàn bộ 5 microservices và stack PLG đều dồn lên `app-a`/`app-b`. Nếu mất trọn 1 AZ, các pod dồn sang `2` App node còn lại có thể đẩy `requests.memory` lên sát giới hạn RAM của `t3.medium` trong vài phút đầu trước khi `Cluster Autoscaler` mở rộng xong node thứ 3 của AZ sống (`max = 3`).
3. **Đánh đổi tính HA tầng điều phối:** Đặt `ArgoCD` (`7.7.16` / `v2.13.3`) ngay trong cụm workload giúp đơn giản hóa bootstrap đồ án nhưng chưa đạt chuẩn hub-and-spoke quản lý đa cụm từ Management Cluster độc lập kèm Redis HA 3 node, đồng thời cần bật `ServerSideDiff=true` kèm annotation `argocd.argoproj.io/compare-options: ServerSideDiff=true` để tương thích schema Kubernetes `1.36`.

### 6.3. Hướng phát triển
1. **Chuyển đổi lên Kubernetes Gateway API & Triển khai lũy tiến:** Áp dụng Gateway API tích hợp AWS Load Balancer Controller hoặc Amazon VPC Lattice để phân tách quyền quản trị hạ tầng mạng và định tuyến dịch vụ, kết hợp phân phối lưu lượng theo trọng số với Prometheus metrics để tự động rollback khi phát hiện lỗi HTTP 5xx.
2. **Nâng cấp Compute sang Karpenter (`m7g.xlarge` `4 vCPU / 16 GiB RAM`) & ArgoCD `2.14+/3.x`:** Thay thế dần App Managed Node Group bằng **Karpenter** sử dụng dòng Graviton non-burstable (`m7g.xlarge` `4 vCPU / 16 GiB RAM`, `c7g.xlarge`) kết hợp `pause-pods` giữ sẵn dung lượng đệm và **Amazon Application Recovery Controller (ARC) Zonal Shift** để cắt lưu lượng khỏi AZ lỗi nhanh; đồng thời nâng cấp `argo-cd` lên `2.14+/3.x` tương thích đầy đủ schema K8s `1.36`.
3. **Hợp nhất truy vấn & lưu trữ chỉ số dài hạn cho Observability (AMP / Thanos / Mimir):** Nâng cấp hai replica Prometheus scrape độc lập lên mô hình lưu trữ dài hạn và chống trùng lặp (deduplicate) như **Amazon Managed Service for Prometheus (AMP)** hoặc **Thanos / Grafana Mimir** trên S3 kết hợp cụm `Alertmanager` đa replica (HA clustering) để đồng bộ lịch sử metric giữa các AZ, đồng thời tách instance RDS PostgreSQL riêng cho Grafana khi mở rộng quy mô doanh nghiệp.

---

## Tài liệu tham khảo

1. Amazon Web Services, *Amazon EKS Best Practices Guides — Security, Reliability, and Networking*, https://aws.github.io/aws-eks-best-practices/
2. AWS Containers, *Retail Store Sample Application (`v1.6.3`)*, GitHub Repository, https://github.com/aws-containers/retail-store-sample-app/tree/v1.6.3
3. Kubernetes SIG Autoscaling, *Kubernetes Cluster Autoscaler on AWS*, https://github.com/kubernetes/autoscaler/tree/master/cluster-autoscaler/cloudprovider/aws
4. Argo Project, *ArgoCD Declarative GitOps & App-of-Apps Pattern*, https://argo-cd.readthedocs.io/
5. HashiCorp, *Terraform S3 Backend and AWS Provider Documentation*, https://developer.hashicorp.com/terraform/language/backend/s3
6. External Secrets Operator, *AWS Secrets Manager Provider & ClusterSecretStore*, https://external-secrets.io/
7. Grafana Labs & Grafana Community, *Loki Helm Chart (`grafana-community/helm-charts`) & Grafana Alloy Documentation*, https://grafana.com/docs/alloy/
8. Kubernetes Authors, *Pod Security Standards (`restricted`) & Network Policies*, https://kubernetes.io/docs/concepts/security/pod-security-standards/

---

## Phụ lục: Cây thư mục dự án và bảng cấu hình `iac/envs/prod.tfvars`

```text
.
├── .github/workflows/ci.yml        # CI kiểm tra Terraform, kubeconform, Helm Loki/Alloy/CA, Trivy
├── .trivyignore                    # Ghi rõ lý do từng mã ngoại lệ (AWS-0040, AWS-0041)
├── iac/
│   ├── 00-bootstrap/               # S3 remote state bucket + KMS
│   ├── 01-network/                 # VPC 10.0.0.0/16, 6 subnets, 2 NAT GW, Endpoints, Flow Logs (30d)
│   ├── 02-security-edge/           # KMS (eks, data), WAFv2, 5 Private ECR (toggle), ACM TLS 1.3 (ClouDNS / Route 53)
│   ├── 03-data/                    # RDS MySQL/PG Multi-AZ, Valkey 7.2 Multi-AZ, DynamoDB, SQS+DLQ, Secrets Manager
│   ├── 04-eks/                     # EKS 1.36, Access Entries, System & app-a/app-b (maxPods 110), Pod Identity
│   ├── 05-platform-addons/         # StorageClass gp3 + Helm ArgoCD + Root Application
│   └── envs/prod.tfvars            # Cấu hình Production (`us-east-1`, Pay-as-you-go HA)
├── gitops/
│   ├── bootstrap/                  # ArgoCD Applications theo sync-wave (1..3, gồm cluster-autoscaler, app-loki, app-alloy)
│   ├── infrastructure/             # 00-monitoring-namespace.yaml, ClusterSecretStore (ESO) & grafana-external-secret.yaml
│   └── apps/retail-store/          # 5 microservices v1.6.3, ESO, HPA (5/5), PDB, NetworkPolicy, Ingress TLS 1.3
├── .gitignore                      # Loại trừ .env*, *.tfstate*, *.pem, *.key và log nhạy cảm
├── README.md
└── BAO_CAO_TONG_KET_TRIEN_KHAI_AWS_EKS.md
```

| Biến / Tham số cấu hình | Giá trị Production (`iac/envs/prod.tfvars`) |
| :--- | :--- |
| `aws_region` / `environment` | `us-east-1` / `prod` (hỗ trợ chuyển `ap-southeast-1`) |
| `domain_name` / `certificate_arn` / `create_route53_zone` | `app.retail-store-project.cloud-ip.cc` / `""` / `false` (CNAME ngoài ClouDNS hoặc bật Route 53) |
| Cơ chế xác thực Pod & `NetworkPolicy` | `IAM Node Role + IMDSv2 (hop=2)` giới hạn `:80` chỉ cho `carts`/`orders` (tích hợp sẵn `EKS Pod Identity` trong `04-eks/pod_identity.tf`) |
| Cơ chế mở rộng Worker Node | `System: 2 × t3.medium` (`min=2, max=2`) + `app-a` & `app-b`: `2..3 × t3.medium`/AZ (`maxPods: 110`) + `Cluster Autoscaler v1.36.2` |
| `single_nat_gateway` | `false` (2 NAT GW độc lập trên 2 AZ) |
| `enable_interface_endpoints` | `true` (`ecr.api`, `ecr.dkr`, `sts`, `secretsmanager`, `sqs`) |
| `enable_private_ecr` | `false` (dùng image đa kiến trúc `public.ecr.aws/aws-containers/*:1.6.3`, có sẵn toggle bật Private ECR) |
| `enable_waf` | `true` (Common + KnownBadInputs + SQLi + RateLimit 2000) |
| `rds_multi_az` & `rds_instance_class` | `true`, `db.t4g.small` (MySQL `8.0` & PostgreSQL `16`) |
| `valkey_num_cache_clusters` & `multi_az_enabled` | `2`, `true` (`cache.t4g.small`, `automatic_failover_enabled = true`) |
| `eks_cluster_version` | `1.36` |
| `flow_log_retention_days` / `control_plane_log_retention_days` | `30` / `30` |
