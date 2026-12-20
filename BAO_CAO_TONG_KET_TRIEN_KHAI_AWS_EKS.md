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
| **Cấu hình triển khai duy nhất (`prod.tfvars`)** | AWS (Pay-as-you-go), vùng `us-east-1` (N. Virginia), 2 Availability Zones (`us-east-1a`, `us-east-1b`) |

---

## Tóm tắt đồ án (Tiếng Việt)

Đồ án thiết kế, triển khai và kiểm chứng thực tế một nền tảng vận hành ứng dụng microservices trên Amazon EKS theo chuẩn AWS Cloud-Native 2-AZ High Availability tại vùng `us-east-1`, tách bạch hoàn toàn lớp tính toán phi trạng thái (stateless) bên trong Kubernetes khỏi các dịch vụ lưu trữ có trạng thái (stateful) do AWS quản lý. Toàn bộ hạ tầng được mã hóa bằng Terraform phân thành 6 tầng phụ thuộc tuyến tính (`00-bootstrap` đến `05-platform-addons`), sử dụng backend S3 remote state và tham số hóa thống nhất qua cấu hình sản xuất duy nhất tại `iac/envs/prod.tfvars` (có thể chuyển vùng sang `ap-southeast-1` qua biến `aws_region`).

Tầng ứng dụng vận hành 5 microservices đa ngôn ngữ từ `aws-containers/retail-store-sample-app` phiên bản `v1.6.3` trên cụm EKS `v1.36.7` (`2` System `t3.medium` cố định + `4–6` App `t3.medium` tách theo 2 AZ `app-a`/`app-b`, `Cluster Autoscaler v1.36.2` và `NodeConfig maxPods: 110`), bàn giao tự động qua ArgoCD App-of-Apps, thu thập log và chỉ số theo mô hình PLG (`kube-prometheus-stack 67.4.0` + `observability-loki 22.6.0` S3 + `grafana/alloy 1.17.0`), bảo vệ biên bằng AWS WAFv2 cùng chứng chỉ ACM HTTPS TLS 1.3 (tên miền `app.retail-store-project.cloud-ip.cc` qua DNS ngoài không tốn phí Route 53 Hosted Zone). Toàn bộ kiểm tra tĩnh (Terraform `00`–`05`, Kustomize/kubeconform, Helm PLG, Trivy `HIGH,CRITICAL`, `bash -n`) và đợt kiểm chứng thực tế trên cụm cơ sở `6 × t3.medium` (`docs/evidence/prod-live-verify.log`) đều đã hoàn tất: `12/12` pod đang chạy (`10` cơ sở + `2` replica `ui` đang mở rộng) đều đạt `1/1 Running` tại `us-east-1b` khi cô lập toàn bộ App node `us-east-1a` (`95s`, `HTTP 200`), WAFv2 chặn SQLi/XSS/LFI với `HTTP 403`, đường truyền PLG trả về log thật của `retail-store`, và failover Multi-AZ thực tế trên RDS MySQL, RDS PostgreSQL cùng ElastiCache Valkey hoàn tất thành công trước khi hủy sạch hạ tầng qua `scripts/99-safe-destroy.sh`. Phần nâng cấp bổ sung (`NodeConfig maxPods: 110`, tách `app-a`/`app-b` và `Cluster Autoscaler v1.36.2`) đã hoàn thiện mã nguồn và đạt kiểm tra tĩnh (`[Chờ thực nghiệm]`).

## Abstract (English)

This capstone project designs, deploys, and verifies a two-Availability-Zone High Availability Kubernetes microservices platform on Amazon EKS in `us-east-1`, cleanly separating stateless Kubernetes workloads from AWS-managed stateful persistence and messaging services. Infrastructure is codified across six modular Terraform layers (`00-bootstrap` through `05-platform-addons`) backed by an S3 remote state store and configured through `iac/envs/prod.tfvars`.

The workload layer runs the five polyglot microservices of `aws-containers/retail-store-sample-app` (`v1.6.3`) on EKS `v1.36.7` (`2` fixed System `t3.medium` nodes + `4–6` App `t3.medium` nodes split across per-AZ groups `app-a`/`app-b` with `Cluster Autoscaler v1.36.2` and `NodeConfig maxPods: 110`) via ArgoCD App-of-Apps, integrates a full PLG observability stack (`kube-prometheus-stack 67.4.0`, S3-backed `Loki 22.6.0`, and `Grafana Alloy 1.17.0`), and enforces edge security with AWS WAFv2 and ACM HTTPS TLS 1.3 (`app.retail-store-project.cloud-ip.cc` via external CNAME DNS validation without Route 53 Hosted Zone fees). Static validation and baseline `6 × t3.medium` live AWS runtime verification (`docs/evidence/prod-live-verify.log`) completed cleanly: all `12/12` active pods migrated and stayed `1/1 Running` in `us-east-1b` during full `us-east-1a` App-node drain (`95s`, `HTTP 200`), WAFv2 returned `HTTP 403` on SQLi/XSS/LFI probes, Loki API returned live `retail-store` logs, and Multi-AZ failovers on RDS MySQL, RDS PostgreSQL, and ElastiCache Valkey succeeded prior to ordered teardown via `scripts/99-safe-destroy.sh`, while the new `maxPods: 110`, per-AZ ASG split, and `Cluster Autoscaler` additions are statically validated and tracked as awaiting live re-run.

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
Trọng tâm của đồ án là **nền tảng CI/CD, IaC và vận hành Kubernetes**, không phát triển lại mã nguồn nghiệp vụ của 5 microservices (sử dụng image đa kiến trúc chính thức `v1.6.3` từ `public.ecr.aws/aws-containers`, đồng thời tích hợp biến `enable_private_ecr` trong `02-security-edge` nếu cần nhân bản sang Private ECR). Toàn bộ hạ tầng triển khai thực tế và kiểm chứng runtime trên **một cấu hình Production (`iac/envs/prod.tfvars`)** tại vùng `us-east-1` (`us-east-1a`, `us-east-1b`) nhằm tối ưu đơn giá theo giờ Pay-as-you-go trong phiên thực nghiệm, đồng thời hỗ trợ đổi vùng sang `ap-southeast-1` qua biến `aws_region`:
- **Mạng & Biên bảo mật:** 2 NAT Gateway độc lập trên 2 AZ (`single_nat_gateway = false`), 5 VPC Interface Endpoints (`ecr.api`, `ecr.dkr`, `sts`, `secretsmanager`, `sqs`), 2 Gateway Endpoints (`s3`, `dynamodb`), AWS WAFv2 và chứng chỉ ACM HTTPS TLS 1.3 gắn tên miền `app.retail-store-project.cloud-ip.cc` qua ClouDNS.
- **Dữ liệu & Tính toán:** RDS MySQL `8.0` và PostgreSQL `16` Multi-AZ (`db.t4g.small`), ElastiCache Valkey `7.2` Multi-AZ 2 node có `automatic_failover`, EKS `1.36` (`v1.36.7-eks-609cc31`) với System Managed Node Group cố định (`2 × t3.medium`, `1`/AZ) và 2 App Managed Node Group tách theo từng AZ (`app-a` & `app-b`, mỗi nhóm `2..3 × t3.medium`, tổng cụm `6..8` node), tích hợp **Cluster Autoscaler (`v1.36.2`)** tự động mở rộng node theo tải kết hợp `NodeConfig maxPods: 110`; đồng thời mã nguồn đã đóng gói sẵn module `Karpenter 1.15.5` và `EKS Pod Identity` (`04-eks/pod_identity.tf`) cho hướng mở rộng quy mô lớn.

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
| **Mở rộng nút tính toán** | **App Managed Node Group tách AZ (`app-a`/`app-b`, `4..6 × t3.medium`) + Cluster Autoscaler `v1.36.2`** *(tích hợp sẵn `Karpenter 1.15.5` cho quy mô lớn)* | Cluster Autoscaler vs Karpenter | Đảm bảo dự phòng tối thiểu `2` App node trên mỗi AZ (`app-a` / `app-b`), tự động scale-out tối đa `3` node/AZ (`8` node toàn cụm) bằng `Cluster Autoscaler v1.36.2` (`balance-similar-node-groups`, `least-waste`) trên Auto Scaling Group có sẵn; trong repo đồng thời tích hợp `app-karpenter.yaml` (`1.15.5`, Graviton `m7g.xlarge` `4 vCPU / 16 GiB RAM`) ở hướng phát triển để tối ưu gom pod qua EC2 Fleet ở quy mô doanh nghiệp. |
| **Danh tính Pod & Secret** | **IAM Node Role + IMDSv2 (`hop=2`)** / **EKS Pod Identity** (`04-eks/pod_identity.tf`) + **ESO** | Cấu hình `aws-auth` ConfigMap, IRSA thủ công hoặc lưu secret tĩnh | EKS Access Entries (`API`) quản trị quyền truy cập cụm tập trung; ESO đồng bộ mật khẩu DB/Valkey từ AWS Secrets Manager; nhánh chạy thực tế dùng Node IAM Role qua IMDSv2 giới hạn `NetworkPolicy` cho `carts`/`orders` và sẵn sàng chuyển sang EKS Pod Identity (`169.254.170.23`). |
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
    classDef opt fill:#ffffff,stroke:#666666,stroke-dasharray: 5 5,color:#111111;

    Client["Người dùng / Client"] --> DNS["DNS ngoài (ClouDNS CNAME)<br/>app.retail-store-project.cloud-ip.cc<br/>+ ACM Certificate TLS 1.3"]
    DNS --> WAF["AWS WAFv2 WebACL (REGIONAL)<br/>Common + KnownBadInputs + SQLi + RateLimit 2000"]
    WAF --> ALB["Application Load Balancer<br/>internet-facing, target-type: ip<br/>HTTPS :443 (TLS 1.3) & HTTP :80 -> 443"]

    subgraph AWSM["AWS-Managed VPC (Control Plane)"]
        EKS_CP["Amazon EKS Control Plane v1.36.7<br/>API Server + Access Entries (API) + KMS Secrets"]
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
            EKS_APP["App Node Groups tách AZ: app-a (1a: 2..3) & app-b (1b: 2..3)<br/>t3.medium, NodeConfig maxPods: 110 (đợt chạy cũ: 17)<br/>5 Microservices (0 PVC) + PLG Stack (Prometheus, Grafana, Loki, Alloy)"]
            EKS_KARP["Karpenter v1.15.5 (m7g.xlarge 4 vCPU/16 GiB)<br/>Cấu hình sẵn sàng thay App Node Group"]
        end

        subgraph Data["Isolated Data Subnets: 10.0.96.0/20 (AZ-a) | 10.0.112.0/20 (AZ-b) | Route: local only"]
            MySQL["RDS MySQL 8.0 Multi-AZ (:3306)<br/>db.t4g.small Primary + Standby"]
            PG["RDS PostgreSQL 16 Multi-AZ (:5432)<br/>db.t4g.small Primary + Standby"]
            Valkey["ElastiCache Valkey 7.2 Multi-AZ (:6379 TLS)<br/>2 nodes cache.t4g.small + automatic failover"]
        end

        GW["VPC Gateway Endpoints (Miễn phí)<br/>S3 + DynamoDB"]
        IF["VPC Interface Endpoints (SG :443 -> 10.0.x.x)<br/>ecr.api, ecr.dkr, sts, secretsmanager, sqs"]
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
    class EKS_KARP opt;
```

**Hình 3.1:** Kiến trúc tổng thể hạ tầng Production AWS Cloud-Native 2-AZ (`us-east-1`). EKS Control Plane (`v1.36.7`) nằm trong AWS-Managed VPC kết nối qua cross-account ENIs vào Data Plane (`2` System + `4–6` App `t3.medium` tách `app-a`/`app-b`) trong VPC `10.0.0.0/16`, tách biệt CloudWatch Logs (Flow Logs + Control Plane Logs) với tầng PLG trong cụm. `*EBS CSI chỉ cấp PVC gp3 cho Prometheus (20Gi), Grafana (5Gi) và Loki TSDB (10Gi) — cả 5 microservices hoàn toàn phi trạng thái (0 PVC)`.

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
            APP1["Private App Subnet 10.0.32.0/19<br/>tag: internal-elb=1, karpenter.sh/discovery"]
            DAT1["Isolated Data Subnet 10.0.96.0/20"]
        end
        subgraph AZ2["Availability Zone B (us-east-1b)"]
            PUB2["Public Subnet 10.0.16.0/20<br/>tag: kubernetes.io/role/elb=1"]
            NAT2["NAT Gateway 1 + EIP"]
            APP2["Private App Subnet 10.0.64.0/19<br/>tag: internal-elb=1, karpenter.sh/discovery"]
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
        ESO -->|"Tạo K8s Secret<br/>(Envelope KMS eks)"| K8SSEC["catalog-db-secret<br/>orders-db-secret<br/>checkout-valkey-secret"]
        K8SSEC -->|"envFrom secretRef"| PODS["catalog, orders, checkout"]
    end

    subgraph IAM["3. Luồng IAM (Node Role thực tế vs Pod Identity tùy chọn)"]
        direction LR
        SA1["carts, orders, loki"] -->|"Chế độ chạy thực tế:<br/>IMDSv2 hop=2 (169.254.169.254:80)"| NODE["EC2 Node IAM Role -> STS"]
        SA1 -.->|"Chế độ chuẩn (04-eks/pod_identity.tf):<br/>169.254.170.23:80 (khóa IMDS)"| PIA["EKS Pod Identity Agent<br/>pods.eks.amazonaws.com -> STS"]
    end

    class C,WAF,ALB,NP,DBSG,SM,ESO,K8SSEC,PODS,SA1,NODE sec;
    class PIA opt;
```

**Hình 4.2:** Mô hình phòng thủ nhiều lớp (Defense in Depth), HTTPS TLS 1.3 ACM, luồng Secret ESO và hai cơ chế cấp quyền IAM. Đối với `checkout-valkey-secret`, `ExternalSecret` ghép chuỗi `rediss://:{{ .auth_token }}@{{ .host }}:{{ .port }}` trực tiếp trước khi nạp vào pod `checkout`; quy tắc egress IMDS trong `NetworkPolicy` chỉ cấp cho `carts` và `orders`, không mở cho `ui`, `catalog` hay `checkout`.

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

Cụm Amazon EKS phiên bản `1.36` (vận hành thực tế trên `v1.36.7-eks-609cc31`) bật đầy đủ 5 luồng Control Plane Logs (`api`, `audit`, `authenticator`, `controllerManager`, `scheduler`), sử dụng cơ chế xác thực `API` (EKS Access Entries), và cài 5 Core Add-ons (`vpc-cni` bật `ENABLE_PREFIX_DELEGATION = "true"`, `coredns` 2 replicas phân tán 2 AZ, `kube-proxy`, `aws-ebs-csi-driver`, `eks-pod-identity-agent`).

Ở tầng tự động mở rộng, nền tảng phân tách rõ hai lớp độc lập:
- **Co giãn cấp Pod (HPA + PDB):** Tất cả **5/5 microservices** (`ui`, `catalog`, `carts`, `checkout`, `orders`) đều cấu hình `HorizontalPodAutoscaler` (`minReplicas: 2`, `maxReplicas: 6`, ngưỡng `CPU 70%`, tổng toàn cụm ứng dụng dao động `10`–`30` pods) kết hợp `PodDisruptionBudget` (`minAvailable: 1`) và `topologySpreadConstraints` theo `topology.kubernetes.io/zone` (`maxSkew: 1`).
- **Co giãn cấp Node (Per-AZ App Node Groups + Cluster Autoscaler):** Đợt kiểm thử thực tế ban đầu chạy `App Managed Node Group` gộp `4 × t3.medium` (`2`/AZ, `MAX_PODS = 17` trên AL2023 mặc định). Từ kết quả kiểm chứng đó, mã nguồn đã được nâng cấp tách thành **2 nhóm App độc lập theo từng AZ (`app-a` tại `us-east-1a` và `app-b` tại `us-east-1b`)**, mỗi nhóm cấu hình `t3.medium` (`min=2, desired=2, max=3` kèm `lifecycle.ignore_changes = [scaling_config[0].desired_size]`, gắn tag auto-discovery `k8s.io/cluster-autoscaler/enabled=true` & `owned`), cho tổng cụm dao động `6–8` EC2 (`2` System cố định `min=desired=max=2` + `4–6` App); đồng thời bổ sung `NodeConfig maxPods: 110` trong `user_data` MIME multipart của App Launch Template và triển khai **Cluster Autoscaler `v1.36.2`** (Helm chart `9.61.0` ở `sync-wave: 1`, `balance-similar-node-groups: true`, `expander: least-waste`, `scale-down-utilization-threshold: "0.5"`). Song song đó, `gitops/bootstrap/app-karpenter.yaml` (`1.15.5`) vẫn được giữ trong repo làm phương án mở rộng EC2 Fleet quy mô lớn.

```mermaid
flowchart TB
    classDef node fill:#f8f9fa,stroke:#333333,color:#111111;
    classDef opt fill:#ffffff,stroke:#666666,stroke-dasharray: 5 5,color:#111111;

    subgraph AWSM["AWS-Managed VPC"]
        CP["EKS Control Plane v1.36.7<br/>Access Entries (API) | 5 Control Plane Logs | KMS Secrets"]
    end

    ENI["Cross-Account ENIs (kubelet :10250 & API Endpoint)"]

    subgraph SYS["System Managed Node Group (2x t3.medium cố định: min=2, max=2, 1/AZ)<br/>Taint: CriticalAddonsOnly=true:NoSchedule | LaunchTemplate IMDS hop=2"]
        S1["Shared System Controllers:<br/>ArgoCD | LBC | ESO | CoreDNS | Metrics Server | Cluster Autoscaler v1.36.2 | EBS CSI*"]
    end

    subgraph APP["App Managed Node Groups tách AZ (NodeConfig maxPods: 110 | lifecycle ignore_changes)"]
        APPA["app-a (us-east-1a): 2..3x t3.medium<br/>workload=app | CA auto-discovery tags"]
        APPB["app-b (us-east-1b): 2..3x t3.medium<br/>workload=app | CA auto-discovery tags"]
        K1["Karpenter v1.15.5 (m7g.xlarge 4 vCPU/16 GiB)<br/>Tùy chọn thay thế khi chạy EC2 Fleet"]
    end

    HA["Cơ chế HA cấp Workload (Cả 5 microservices: 0 PVC, hoàn toàn stateless)<br/>HPA (5/5 services): minReplicas=2, maxReplicas=6 (CPU 70% => 10..30 pods)<br/>PDB: minAvailable=1 | TopologySpread: zone (maxSkew=1, ScheduleAnyway)<br/>Probes: startupProbe + readinessProbe + livenessProbe"]

    CP <--> ENI
    ENI --> SYS
    ENI --> APP
    S1 -.->|"Scale 2..3 nodes/AZ<br/>(6..8 tổng cụm)"| APPA & APPB
    APP --> HA

    class CP,ENI,SYS,S1,APPA,APPB,HA node;
    class K1 opt;
```

**Hình 4.4:** Phân tách AWS-Managed Control Plane, Data Plane (`System 2x t3.medium` cố định / `app-a` & `app-b` `2..3x t3.medium` kèm `Cluster Autoscaler v1.36.2`) và cơ chế HA cấp Pod. Nhãn taint `CriticalAddonsOnly=true:NoSchedule` bảo vệ **Shared System Controllers** khỏi workload ứng dụng (`*EBS CSI chỉ phục vụ PVC gp3 cho Prometheus 20Gi, Grafana 5Gi và Loki 10Gi — cả 5 microservices hoàn toàn stateless, dùng 0 PVC`). Toàn bộ 5 microservices đều gắn HPA `2..6`, còn `Cluster Autoscaler` xử lý tình huống pod `Pending` khi thiếu tài nguyên node.

### 4.5. Cấu trúc IaC 6 tầng và Bàn giao GitOps ArgoCD (`iac/00`–`05`, `gitops/bootstrap/`)

Mã nguồn Terraform tách thành 6 lớp theo thứ tự triển khai từ dưới lên trên; mỗi lớp đọc thông số đầu ra của lớp trước qua `terraform_remote_state` trên S3 và không giữ file `.tfstate` ở thư mục gốc. Lớp `05-platform-addons` cài đặt Helm chart `argo-cd` (`7.7.16`) và `argocd-apps` (`2.0.2`) để tạo Root Application `platform-bootstrap`, từ đó ArgoCD triển khai tuần tự theo trường `argocd.argoproj.io/sync-wave`.

```mermaid
flowchart LR
    classDef tf fill:#f8f9fa,stroke:#333333,color:#111111;
    classDef git fill:#ffffff,stroke:#333333,color:#111111;
    classDef opt fill:#ffffff,stroke:#666666,stroke-dasharray: 5 5,color:#111111;

    subgraph TF["Terraform Layers (Backend: S3 State)"]
        L0["00-bootstrap<br/>S3 State Bucket"] --> L1["01-network<br/>VPC + 2 NAT + 5 IF Endpoints"]
        L1 --> L2["02-security-edge<br/>KMS + WAFv2 + ACM TLS 1.3"]
        L2 --> L3["03-data<br/>RDS Multi-AZ + Valkey + DDB + SQS"]
        L3 --> L4["04-eks<br/>EKS 1.36.7 + System/app-a/app-b + maxPods 110"]
        L4 --> L5["05-platform-addons<br/>gp3 SC + ArgoCD 7.7.16"]
    end

    L5 --> ROOT["ArgoCD Root App<br/>platform-bootstrap<br/>path: gitops/bootstrap"]

    subgraph W1["sync-wave: 1 (Add-ons lõi)"]
        A1["aws-load-balancer-controller (1.11.0)"]
        A2["external-secrets (0.12.1)"]
        A3["metrics-server (3.12.2)"]
        A5["cluster-autoscaler (9.61.0 / v1.36.2)"]
        A4["karpenter (1.15.5) - tùy chọn"]
    end

    subgraph W2["sync-wave: 2 (Cấu hình & PLG Observability)"]
        B1["infrastructure-configs<br/>(ClusterSecretStore)"]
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
    class A4 opt;
```

**Hình 4.5:** Chuỗi phụ thuộc Terraform 6 tầng và thứ tự `sync-wave` trong ArgoCD App-of-Apps. Việc phân wave đảm bảo `aws-load-balancer-controller`, `external-secrets` (cài CRD), `metrics-server` và `cluster-autoscaler` ở wave `1` chạy ổn định trước khi `ClusterSecretStore` và cụm PLG (`observability-prometheus`, `observability-loki`, `observability-alloy`) khởi tạo ở wave `2`, tiếp đến 5 microservices đồng bộ ở wave `3`; `app-karpenter.yaml` nằm sẵn trong thư mục bootstrap cho phương án EC2 Fleet.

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

Về giám sát vận hành, kiến trúc sử dụng trọn bộ **PLG (Prometheus – Loki – Grafana)** ngay trong `gitops/bootstrap/`: `kube-prometheus-stack` (`67.4.0`) thu thập chỉ số và bổ sung `additionalDataSources` trỏ về `http://observability-loki.monitoring.svc.cluster.local:3100`; `app-loki.yaml` dùng chart OSS `grafana-community/loki` (`22.6.0`, Loki `3.7.11`) ở chế độ `SingleBinary` (`TSDB v13`) đẩy chunk/index lên Amazon S3 qua VPC Gateway Endpoint; `app-alloy.yaml` triển khai `Grafana Alloy` (`1.17.0`, thay thế Promtail đã EOL từ 02/03/2026) dạng `DaemonSet` (gắn `emptyDir` cho `/tmp` kèm `readOnlyRootFilesystem: true`) thu thập log container theo từng node qua Kubernetes API (không mount `hostPath` đặc quyền) với RBAC tối thiểu (`pods`, `pods/log`, `namespaces`).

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
        Alloy["Grafana Alloy (1.17.0 DaemonSet)<br/>Minimal RBAC + /tmp emptyDir"]
        Loki["observability-loki (22.6.0 / 3.7.11)<br/>SingleBinary TSDB v13 + PVC 10Gi gp3"]
        S3["Amazon S3 Loki Bucket<br/>(Gateway VPCE + KMS SSE)"]
        Graf["Grafana (ClusterIP)<br/>PVC 5Gi gp3 | Datasource: Prom + Loki"]
        Prom --> AM
        Prom --> Graf
        Alloy -->|"Push :3100<br/>observability-loki"| Loki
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

Bảng kiểm chuẩn dưới đây đối chiếu 4 trạng thái thực tế của từng thành phần tại `us-east-1` (`prod.tfvars`), tách rõ kết quả kiểm tra tĩnh tại `docs/evidence/static-validation-prod.log`, kết quả kiểm tra CI GitHub Actions (Run `50618307102` và `50617556578`) và kết quả thực thi trên hạ tầng AWS thật tại `docs/evidence/prod-live-verify.log`.

| Thành phần | Đã viết code | Đã kiểm tra tĩnh (`prod`) | Đã deploy AWS (`us-east-1`) | Đã verify runtime | Nguồn bằng chứng |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `iac/00-bootstrap` (S3 Remote State) | Có | Đạt (`fmt` + `validate` + `trivy`) | Có (tái sử dụng S3 state bucket `<state-bucket>` với prefix `prod/`) | Đạt (lưu tách state `01`–`05`) | `static-validation-prod.log` |
| `iac/01-network` (VPC + 2 NAT GW + 5 IF Endpoints) | Có | Đạt (`fmt` + `validate` + `trivy`, `0` lỗi) | Có (`32` resources: `vpc-068c09b33768c8d2d`) | Đạt (`nslookup` 5 IF Endpoints về `10.0.x.x`) | `prod-live-verify.log` |
| `iac/02-security-edge` (KMS + WAFv2 + ACM TLS 1.3) | Có | Đạt (`fmt` + `validate` + `trivy`) | Có (`6` resources: 2 KMS, WAFv2, ACM `ISSUED`) | Đạt (HTTPS TLS 1.3 `200`, HTTP `301`, WAF `403`) | `prod-live-verify.log` |
| `iac/03-data` (RDS Multi-AZ + Valkey 2-AZ + DDB + SQS) | Có | Đạt (`fmt` + `validate` + `trivy`) | Có (`20` resources + Secrets Manager) | Đạt (RDS MySQL/PG failover `73s`/`77s`; Valkey đảo AZ) | `prod-live-verify.log` |
| `iac/04-eks` (đợt chạy gốc `1.36.7` + `6 × t3.medium` + Loki S3) | Có | Đạt (`fmt` + `validate`, `.trivyignore` `AWS-0040`/`AWS-0041`) | Có (`13` resources + S3 `retail-store-prod-loki-logs-<account-id>`) | Đạt (`6/6` nodes `Ready`, `MAX_PODS=17`, `~6.43 GiB` RAM/AZ, Loki S3 upload) | `prod-live-verify.log` |
| `iac/04-eks` nâng cấp (`NodeConfig maxPods: 110` + tách `app-a`/`app-b` `2..3/AZ` + `ignore_changes`) | Có | Đạt (`fmt` + `validate` + `trivy`) | `[Đã viết code & kiểm tra tĩnh — Chờ thực nghiệm]` | `[Đã viết code & kiểm tra tĩnh — Chờ thực nghiệm]` | `static-validation-prod.log` |
| `iac/05-platform-addons` (`gp3` SC + ArgoCD `7.7.16`) | Có | Đạt (`fmt` + `validate` + `trivy`) | Có (`4` resources + Root App `platform-bootstrap`) | Đạt (ArgoCD `100%` pods `Running`, bootstrap 3 waves) | `prod-live-verify.log` |
| `gitops/bootstrap` (LBC, ESO, Metrics; `Karpenter 1.15.5` tùy chọn) | Có | Đạt (`kustomize` + `kubeconform` + `trivy`) | Đạt LBC, ESO, Metrics; `Karpenter` chờ kích hoạt | Đạt LBC/ESO/Metrics (`HPA` cả `5/5` services; `ui` scale `2 -> 6`); Karpenter `[Chờ thực nghiệm]` | `prod-live-verify.log` |
| `Cluster Autoscaler` (`app-cluster-autoscaler.yaml`, chart `9.61.0` / `v1.36.2`) | Có | Đạt (`kustomize` + `kubeconform` + `helm template` `8/8` + `trivy`) | `[Đã viết code & kiểm tra tĩnh — Chờ thực nghiệm]` | `[Đã viết code & kiểm tra tĩnh — Chờ thực nghiệm]` | `static-validation-prod.log` |
| `PLG Stack` (`Prometheus 67.4.0` + `Loki 22.6.0` + `Alloy 1.17.0`) | Có | Đạt (`helm template` + `kubeconform`: Loki `8/8`, Alloy `6/6`) | Có (`prometheus 2/2`, `grafana 3/3`, `loki 1/1`, `alloy 6/6`) | Đạt (Loki API trả log thật của `retail-store`) | `prod-live-verify.log` |
| `gitops/apps/retail-store` (TLS 1.3 + `NetworkPolicy` + HPA/PDB) | Có | Đạt (`kustomize` + `kubeconform -strict`: 39 valid, 3 CRDs + `trivy`) | Có (`10/10` pods cơ sở; `12/12` lúc đo sau burst `ui`) | Đạt (PSS `restricted`, drain `us-east-1a` `95s` → `12/12` trên `1b`) | `prod-live-verify.log` |
| `scripts/*.sh` (`00` + `describe-auto-scaling-groups`, `01`, `02 --test-node-scale`, `03`, `99`) | Có | Đạt (`bash -n` cả 5 scripts) | Không áp dụng | Đạt `02 --mode prod` (6 bước cơ sở) & `03`; `--test-node-scale` `[Chờ thực nghiệm]` | `prod-live-verify.log` |
| `.github/workflows/ci.yml` (`trivy-action@v0.35.0` + lockfile) | Có | Đạt (đồng bộ 100% với `01-validate-all.sh`) | Không áp dụng | Đạt (Run `50617556578` & `50618307102`: cả 2 job `success`) | GitHub Actions CI |

### 5.2. Kịch bản kiểm thử HA, Failover và Bảo mật (`scripts/02-ha-test-suite.sh --mode prod`)

Script `scripts/02-ha-test-suite.sh --mode prod` (phối hợp với `scripts/03-print-dns-records.sh`) thực thi toàn bộ 6 nhóm kiểm thử thực tế trên cụm đang chạy tại `us-east-1` và ghi nhận log vào `docs/evidence/prod-live-verify.log`. Sau khi hoàn tất lấy bằng chứng, `scripts/99-safe-destroy.sh` xóa Root App ArgoCD và Ingress để LBC giải phóng ALB/ENI, gỡ PVC `monitoring`, làm rỗng bucket S3 của Loki và hủy ngược tầng `05` → `01`.

```mermaid
flowchart LR
    classDef test fill:#f8f9fa,stroke:#333333,color:#111111;
    classDef clean fill:#ffffff,stroke:#333333,color:#111111;

    subgraph Suite["Kịch bản kiểm thử Production (02-ha-test-suite.sh --mode prod)"]
        T1["1. PSS restricted & Node Distribution<br/>Từ chối privileged: true<br/>Check 6 nodes qua 2 AZ (MAX_PODS=17)"]
        T2["2. Drain 1 AZ (us-east-1a App Nodes)<br/>Drain 2 node 1a -> 12/12 pods 1b (95s)<br/>Uncordon node sau kiểm thử"]
        T3["3. PLG Log, TLS 1.3 & WAFv2<br/>Loki API log retail-store<br/>dig CNAME, curl TLS 1.3 & WAF 403"]
        T4["4. Failover Multi-AZ, Endpoints & HPA<br/>RDS MySQL/PG & Valkey failover<br/>5 IF Endpoints 10.0.x.x & burst HPA ui 2->6"]
    end

    subgraph Teardown["Chuỗi Teardown an toàn (99-safe-destroy.sh)"]
        D1["Xóa ArgoCD Root App & Ingress<br/>(LBC gỡ ALB, tránh kẹt SG/ENI)"] --> D2["Xóa PVC monitoring & làm rỗng<br/>S3 bucket Loki"]
        D2 --> D3["Terraform destroy ngược<br/>05 -> 04 -> 03 -> 02 -> 01"]
        D3 --> D4["Xác minh 0 tài nguyên sống<br/>(Giữ state bucket & RDS cleanup)"]
    end

    Suite --> Teardown

    class T1,T2,T3,T4 test;
    class D1,D2,D3,D4 clean;
```

**Hình 5.1:** Kịch bản kiểm thử Production HA/Bảo mật và trình tự hủy hạ tầng an toàn. Việc xóa ArgoCD Root Application cùng `Ingress` trước khi chạy `terraform destroy` ngăn `selfHeal` tạo lại ALB và giúp AWS Load Balancer Controller thu hồi ENI/Security Group sạch sẽ; làm rỗng bucket S3 của Loki trước khi hủy hạ tầng giúp tránh lỗi `BucketNotEmpty`.

| Kịch bản kiểm thử | Kết quả đo thực tế (`docs/evidence/prod-live-verify.log`) | Trạng thái |
| :--- | :--- | :--- |
| **1. Pod Security Admission (`restricted`)** | `kubectl run` với `privileged: true` trong namespace `retail-store` bị Admission Webhook từ chối ngay; xác minh nhãn `enforce=restricted`. | **Đạt** |
| **2. Phân bổ Node qua 2 AZ & `MAX_PODS`** | Cụm gồm `6 × t3.medium` (`2` System + `4` App, chia đều `us-east-1a` & `us-east-1b`), `MAX_PODS = 17` trên mỗi node (`34` slot App mỗi AZ). | **Đạt** |
| **3. Drain toàn bộ App nodes `us-east-1a`** | Cô lập cả `ip-10-0-34-214.ec2.internal` và `ip-10-0-41-179.ec2.internal` khi cụm đang có `12` pod ứng dụng (`10` pod cơ sở + `2` replica `ui` đang mở rộng): **`0` pod `retail-store` bị `Pending`**, **`12/12` pods `1/1 Running` trên 2 node `us-east-1b` (`ip-10-0-68-113`, `ip-10-0-71-229`)**, phục hồi đủ deployments trong **`95s`**, web trả **`HTTP 200`**. *(Ghi nhận trung thực: 2 pod Prometheus/Grafana tạm `Pending` do `gp3` EBS PVC gắn theo `us-east-1a` và tự chạy lại khi `uncordon`.)* | **Đạt** |
| **4. PLG Observability (`Alloy -> Loki -> S3`)** | `observability-loki-0` (`1/1 Running`), `observability-alloy` (`6/6` pods `2/2 Running`); truy vấn HTTP `/loki/api/v1/query_range` trả về stream log thật của `namespace=retail-store` (và đã upload các tệp `.tsdb.gz` lên S3 bucket). | **Đạt** |
| **5. HTTPS TLS 1.3 (ACM CNAME) & WAFv2** | `HTTP -> HTTPS` redirect **`HTTP 301`**, `GET https://app.retail-store-project.cloud-ip.cc/` trả **`HTTP 200`**; `openssl s_client -tls1_3` xác nhận **`Protocol: TLSv1.3`**, **`Cipher: TLS_AES_128_GCM_SHA256`**, **`Verify return code: 0 (ok)`** (`CN=app.retail-store-project.cloud-ip.cc`); WAFv2 chặn cả 3 mẫu với **`SQLi=403, XSS=403, LFI=403`**. | **Đạt** |
| **6. Multi-AZ Failover RDS MySQL & PostgreSQL** | `retail-store-prod-catalog-mysql`: RDS Event `failover started` → `completed` (`40s`), `available` RTO = **`73s`**, HTTP non-200 = **`2/10`** trên `/catalog`. `retail-store-prod-orders-pg`: RDS Event `failover` (`40s`), `available` RTO = **`77s`**, HTTP non-200 = **`0/12`**. | **Đạt** |
| **7. Multi-AZ Failover ElastiCache Valkey** | `valkey-001` (`us-east-1a`: `replica` → **`primary`**) và `valkey-002` (`us-east-1b`: `primary` → **`replica`**) đảo vai trò thật qua 2 AZ; trong `47s` thăm dò ghi nhận HTTP non-200 = **`1/15`**. | **Đạt** |
| **8. VPC Interface Endpoints Private DNS** | `nslookup` từ pod trong `retail-store` cho cả 5 dịch vụ (`api.ecr`, `dkr.ecr`, `sts`, `secretsmanager`, `sqs`) đều phân giải về dải IP private `10.0.x.x` trên 2 AZ (`10.0.44.105`/`10.0.77.6`, `10.0.52.97`/`10.0.77.86`, `10.0.46.195`/`10.0.94.16`, `10.0.47.42`/`10.0.78.24`, `10.0.85.88`/`10.0.49.182`). | **Đạt** |
| **9. HPA Burst Load Test & Cluster Autoscaler** | Cả **5/5 microservices** (`ui`, `catalog`, `carts`, `checkout`, `orders`) đều bật `HPA` (`2..6`, CPU `70%`). Sau burst tải 60s GET `/catalog`, `HPA ui` đạt `111%/70%` và scale-out `2` → **`6` replicas** (`63%/70%`), trong khi `carts` (`31%`), `catalog` (`19%`), `checkout` (`8%`), `orders` (`2%`) giữ `2` replicas. Kịch bản `--test-node-scale` (`Cluster Autoscaler v1.36.2` trên `app-a`/`app-b`) đã viết xong, chưa chạy trên AWS thật. | **Đạt (HPA)** / `[Đã viết code & kiểm tra tĩnh — Chờ thực nghiệm CA]` |

### 5.3. Phân tích chi phí vận hành (FinOps `prod.tfvars` tại `us-east-1`)

Các con số dưới đây là **ước tính tham khảo** cho 730 giờ chạy liên tục mỗi tháng dựa trên đơn giá AWS tại vùng `us-east-1` (`prod.tfvars`), chưa tính biến động Data Transfer Out theo tải người dùng thật. Trong thực nghiệm của đồ án, toàn bộ hạ tầng chỉ vận hành theo phiên kiểm thử vài giờ rồi hủy sạch qua `scripts/99-safe-destroy.sh`, giữ chi phí thực tế ở mức **~\$0.85 – \$1.00/giờ**.

| Thành phần hạ tầng | Thông số thực tế (`us-east-1`, `prod.tfvars`) | Ước tính 24/7 (/tháng) |
| :--- | :--- | :--- |
| EKS Control Plane | 1 cluster (`v1.36.7`) | ~\$73 |
| NAT Gateway | 2 NAT GW độc lập trên 2 AZ (`single_nat_gateway=false`) | ~\$65 |
| VPC Interface Endpoints | 5 endpoints (`ecr.api`, `ecr.dkr`, `sts`, `secretsmanager`, `sqs`) × 2 AZ | ~\$73 |
| Worker Nodes (System + App) | `6 × t3.medium` cơ sở (`2` System + `4` App qua `app-a`/`app-b`; mỗi node `t3.medium` tăng thêm khi scale ~\$30/tháng, tối đa `8` nodes) | ~\$180 *(cơ sở `6` node)* |
| RDS MySQL + RDS PostgreSQL | 2 × `db.t4g.small` Multi-AZ | ~\$96 |
| ElastiCache for Valkey | 2 × `cache.t4g.small` Multi-AZ (`automatic_failover=true`) | ~\$46 |
| EBS `gp3` + S3 Loki | 35 GiB EBS `gp3` (Prometheus 20Gi, Grafana 5Gi, Loki 10Gi) + S3 bucket | ~\$5–\$8 |
| ALB + WAFv2 + SQS + DynamoDB + CloudWatch Logs | Flow Logs (30d) + Control Plane Logs (30d) + ACM (`\$0`) | ~\$30–\$45 |
| **Tổng ước tính (nếu chạy 24/7)** | | **~\$568 – \$586 / tháng** |

Bảng trên tách rạch ròi ba kênh lưu trữ dữ liệu vận hành: (1) **AWS CloudWatch Logs** chỉ thu VPC Flow Logs và 5 luồng EKS Control Plane Logs bên ngoài cụm; (2) **Amazon EBS `gp3`** gắn PVC đơn AZ phục vụ TSDB cục bộ của Prometheus (`20Gi`), Grafana (`5Gi`) và chỉ mục ngắn hạn của Loki (`10Gi`); (3) **Amazon S3 (`retail-store-prod-loki-logs-<account-id>`)** lưu trữ chunk/index log ứng dụng từ Grafana Alloy qua S3 Gateway VPC Endpoint miễn phí.

### 5.4. Nhật ký sự cố kỹ thuật và cách xử lý

Bảng dưới đây tổng hợp 6 sự cố kỹ thuật thực tế phát hiện trong quá trình kiểm thử tĩnh, CI/CD và triển khai trực tiếp trên cụm EKS `v1.36.7`:

| STT | Vấn đề kỹ thuật phát hiện | Nguyên nhân gốc | Cách khắc phục & Bài học |
| :--- | :--- | :--- | :--- |
| 1 | `observability-alloy` lỗi `CrashLoopBackOff` (`mkdir /tmp/alloy: read-only file system`) & không gửi log về Loki | `app-alloy.yaml` bật `readOnlyRootFilesystem: true` nhưng chưa mount `emptyDir` cho `/tmp`, đồng thời trỏ sai DNS thành `loki.monitoring.svc...` thay vì tên Service thật `observability-loki` | Thêm `controller.volumes.extra` (`emptyDir: {}`) + `alloy.mounts.extra` (`/tmp`), sửa URL đẩy/truy vấn tại `app-alloy.yaml`, `app-observability.yaml`, `02-ha-test-suite.sh` thành `observability-loki.monitoring.svc.cluster.local:3100`; toàn bộ `6/6` pod Alloy chạy xanh `2/2 Running`. |
| 2 | ArgoCD `v2.13.3` báo `ComparisonError` (`.status.terminatingReplicas: field not declared in schema`) trên `observability-prometheus` | Kubernetes `1.36` bổ sung trường `.status.terminatingReplicas` trên `Deployment`, trong khi lược đồ OpenAPI nội bộ của ArgoCD `v2.13.3` chưa khai báo trường này khi bật `ServerSideApply=true` | Cấu hình `ServerSideDiff=false` và xác nhận thực tế toàn bộ pod `monitoring` (`prometheus`, `grafana`, `alertmanager`, `operator`, `kube-state-metrics`, `node-exporter`) đều đã tạo đủ và `Running` với `0` restarts. |
| 3 | Pod Prometheus/Grafana tạm `Pending` khi drain toàn bộ node `us-east-1a` | PVC `gp3` (`20Gi`, `5Gi`) sử dụng EBS gắn cục bộ tại `us-east-1a` (`WaitForFirstConsumer`), không thể tự chuyển AZ sang `us-east-1b` như các pod stateless `retail-store` | Xác nhận `12/12` pod `retail-store` chuyển sang `us-east-1b` đạt `HTTP 200`, ghi nhận đây là đánh đổi tất yếu của RWO EBS đơn AZ và đưa ra hướng tách AMP/Mimir + RDS ở Mục 6.3. |
| 4 | `Karpenter 1.1.1` không tương thích K8s `1.36` & lỗi `catalog` DSN MySQL | Karpenter `1.1.1` chỉ hỗ trợ tới K8s `1.32`; `catalog` (Go) nối mật khẩu thô bằng `fmt.Sprintf` khiến ký tự đặc biệt gây `Error 1045` | Nâng `app-karpenter.yaml` lên `1.15.5` (kèm phương án `App Managed Node Group 4 × t3.medium` cho kiểm thử) và đặt `special = false` cho `random_password.catalog_db`. |
| 5 | Thiếu quy tắc WAF SQLi & lỗi script kiểm thử `curl` trên Windows Git Bash | Bộ rule mặc định thiếu `SQLi`; khi chạy `02-ha-test-suite.sh` với `MSYS_NO_PATHCONV=1`, tham số `-o /dev/null` khiến `curl` thoát lỗi sau khi in mã HTTP (nối chuỗi `200000`, `403000`) | Bổ sung `AWSManagedRulesSQLiRuleSet` (`priority 25`) và `app-metrics-server.yaml`; thay bằng hàm `http_status()` đọc dòng cuối `-w "\n%{http_code}"`, xác nhận chuẩn `HTTP 301`, `200` và `SQLi/XSS/LFI=403`. |
| 6 | CI GitHub Actions fail cả 2 job chính | `.terraform.lock.hcl` thiếu hash `zh:` cho `ubuntu-latest` và `trivy-action@0.29.0` thiếu tiền tố `v` | Đồng bộ hash `zh:` cho tất cả layer Terraform, nâng `aquasecurity/trivy-action@v0.35.0`, và cấu hình `.trivyignore` (`AWS-0040`/`AWS-0041`); Run `50617556578` và `50618307102` đều `success`. |

---

## Chương 6: Kết luận và hướng phát triển

### 6.1. Đối chiếu kết quả đạt được với mục tiêu đề ra
- **Mục tiêu 1 (IaC Production 2-AZ đồng nhất):** Hoàn thành 6 lớp Terraform chuẩn hóa qua `iac/envs/prod.tfvars` (`us-east-1`), vượt qua kiểm tra tĩnh lẫn CI GitHub Actions và triển khai thành công từ `01-network` đến `05-platform-addons`.
- **Mục tiêu 2 (Ứng dụng phi trạng thái & bảo mật đa tầng):** Vận hành thực tế toàn bộ **5/5 microservices** `retail-store-sample-app` (`v1.6.3`: `10/10` pods cơ sở, `12/12` pods lúc đo drain, tối đa `6` replicas/service qua HPA) dưới `PSS restricted`, `PDB`, `TopologySpread`, `NetworkPolicy`, HTTPS TLS 1.3 (ACM + ClouDNS CNAME) và AWS WAFv2 (`403` cho SQLi/XSS/LFI); kiểm chứng `12/12` pod đang hoạt động đều chuyển sang `us-east-1b` an toàn khi cô lập toàn bộ App node `us-east-1a` (`95s`, `HTTP 200`).
- **Mục tiêu 3 (GitOps & PLG Observability):** ArgoCD đồng bộ toàn bộ stack vận hành và PLG (`Prometheus 67.4.0` + `Loki 22.6.0` S3 + `Alloy 1.17.0`), chứng minh thành công luồng thu log từ pod ứng dụng đẩy qua Loki vào S3 và truy vấn trực tiếp qua HTTP API; đã tích hợp thêm `Cluster Autoscaler v1.36.2`, `app-a`/`app-b` và `NodeConfig maxPods: 110` cho kiểm chứng tiếp theo.
- **Mục tiêu 4 (Chịu lỗi Managed Data & Vận hành sạch):** Thực nghiệm failover Multi-AZ thành công trên RDS MySQL (`73s`), RDS PostgreSQL (`77s`) và ElastiCache Valkey (`us-east-1a` ↔ `us-east-1b`), kiểm chứng 5 VPC Interface Endpoints nội bộ (`10.0.x.x`), HPA `ui` scale-out `2 -> 6` và quy trình teardown an toàn tránh treo tài nguyên.

### 6.2. Hạn chế và đánh đổi kiến trúc hiện tại
1. **Giới hạn dung lượng RAM `2 × t3.medium` ở 1 AZ và ngưỡng `8` node toàn cụm:** Với tải nền `10` pod `retail-store` (`1.60 vCPU / 3.71 GiB`) cộng PLG (`0.55 vCPU / 1.47 GiB`), tổng request là **`~2.15 vCPU / ~5.18 GiB`**, nằm gọn trong dung lượng khả dụng của `2 × t3.medium` tại 1 AZ (**`~3.86 vCPU / ~6.43 GiB`**, còn dư khoảng **`~1.25 GiB` RAM**). Dù phiên bản mã mới đã tách `app-a`/`app-b`, mở `NodeConfig maxPods: 110` và tích hợp `Cluster Autoscaler v1.36.2` cho phép `app-b` mở rộng từ `2 → 3` node, việc cộng thêm `1` node `t3.medium` chỉ bổ sung khoảng **`~2.7–2.9 GiB` RAM ròng** sau khi trừ DaemonSets (`aws-node`, `kube-proxy`, `ebs-csi-node`, `eks-pod-identity-agent`, `node-exporter`, `alloy`) và chạm trần `8` node toàn cụm (`2` System + `6` App); do đó nếu cả `5/5` microservices đồng thời scale hết mức `maxReplicas: 6` (`30` pods) đúng lúc mất `1` AZ, cụm `t3.medium` vẫn chạm giới hạn bộ nhớ. *(Ngoài ra, bản nâng cấp `maxPods: 110`, `app-a`/`app-b` và `Cluster Autoscaler v1.36.2` đang ở trạng thái `[Đã viết code & kiểm tra tĩnh — Chờ thực nghiệm]` cùng `Karpenter 1.15.5` và `EKS Pod Identity`.)*
2. **Phụ thuộc vùng lưu trữ EBS đơn AZ của Prometheus & Grafana:** Thực nghiệm drain `us-east-1a` cho thấy tuy ứng dụng `retail-store` (`0 PVC`) hoàn toàn miễn nhiễm mất 1 AZ, nhưng cụm giám sát nội bộ dùng PVC `gp3` (`20Gi`, `5Gi`) vẫn gắn vào 1 AZ cụ thể cho tới khi node đó phục hồi.
3. **Đánh đổi tính HA tầng điều phối:** Đặt `ArgoCD` ngay trên cụm workload giúp đơn giản hóa bootstrap đồ án nhưng chưa đạt chuẩn hub-and-spoke quản lý đa cụm từ Management Cluster độc lập kèm Redis HA 3 node; ngoài ra phiên bản ArgoCD `7.7.16` (`v2.13.3`) xuất hiện cảnh báo `ServerSideApply` schema `.status.terminatingReplicas` khi theo dõi Kubernetes `1.36`.

### 6.3. Hướng phát triển
1. **Chuyển đổi lên Kubernetes Gateway API & Triển khai lũy tiến:** Áp dụng Gateway API tích hợp AWS Load Balancer Controller hoặc Amazon VPC Lattice để phân tách quyền quản trị hạ tầng mạng và định tuyến dịch vụ, kết hợp phân phối lưu lượng theo trọng số với Prometheus metrics để tự động rollback khi phát hiện lỗi HTTP 5xx.
2. **Nâng cấp Compute sang Karpenter (`m7g.xlarge` `4 vCPU / 16 GiB RAM`) & ArgoCD `2.14+/3.x`:** Kích hoạt **Karpenter `1.15.5`** (`m7g.xlarge` `4 vCPU / 16 GiB RAM`, `c7g.xlarge`) kết hợp `pause-pods` giữ sẵn dung lượng đệm và **Amazon Application Recovery Controller (ARC) Zonal Shift** để cắt lưu lượng khỏi AZ lỗi nhanh; đồng thời nâng cấp `argo-cd` lên `2.14+/3.x` tương thích schema K8s `1.36`.
3. **Tách Observability chuẩn Multi-AZ:** Chuyển Prometheus sang ghi dài hạn lên Amazon Managed Service for Prometheus (AMP) hoặc Mimir/Thanos trên S3 và kết nối Grafana với RDS PostgreSQL để không phụ thuộc ổ đĩa EBS gắn theo một AZ.

---

## Tài liệu tham khảo

1. Amazon Web Services, *Amazon EKS Best Practices Guides — Security, Reliability, and Networking*, https://aws.github.io/aws-eks-best-practices/
2. AWS Containers, *Retail Store Sample Application (`v1.6.3`)*, GitHub Repository, https://github.com/aws-containers/retail-store-sample-app/tree/v1.6.3
3. Karpenter Project, *Karpenter Documentation (`v1` API — `NodePool` & `EC2NodeClass`)*, https://karpenter.sh/docs/
4. Argo Project, *ArgoCD Declarative GitOps & App-of-Apps Pattern*, https://argo-cd.readthedocs.io/
5. HashiCorp, *Terraform S3 Backend and AWS Provider Documentation*, https://developer.hashicorp.com/terraform/language/backend/s3
6. External Secrets Operator, *AWS Secrets Manager Provider & ClusterSecretStore*, https://external-secrets.io/
7. Grafana Labs & Grafana Community, *Loki Helm Chart (`grafana-community/helm-charts`) & Grafana Alloy Documentation*, https://grafana.com/docs/alloy/
8. Kubernetes Authors, *Pod Security Standards (`restricted`) & Network Policies*, https://kubernetes.io/docs/concepts/security/pod-security-standards/

---

## Phụ lục

### Phụ lục A: Tóm lược các tệp bằng chứng (`docs/evidence/`)

1. **`docs/evidence/static-validation-prod.log` (kiểm tra tĩnh cục bộ & CI Run `50618307102`):**
   - `terraform fmt -check -recursive iac` → `[PASS]`
   - `terraform validate` cả 6 lớp (`00-bootstrap` đến `05-platform-addons`) → `Success! The configuration is valid.`
   - `kubectl kustomize` + `kubeconform -strict`: `gitops/bootstrap`, `gitops/infrastructure`, `gitops/apps/retail-store` (`39` valid, `3` CRDs skipped) → `[PASS]`
   - `helm template` + `kubeconform -strict`: `grafana-community/loki` `22.6.0` (`8` resources valid) và `grafana/alloy` `1.17.0` (`6` resources valid) → `[PASS]`
   - `trivy config --severity HIGH,CRITICAL --exit-code 1` (trên `iac/` và `gitops/`, dùng `.trivyignore` cho 2 ngoại lệ có chủ đích `AWS-0040`/`AWS-0041`) → `[PASS]` (`0` lỗi chưa miễn trừ)
   - `bash -n scripts/*.sh` cả 5 tệp (`00-preflight-check.sh`, `01-validate-all.sh`, `02-ha-test-suite.sh`, `03-print-dns-records.sh`, `99-safe-destroy.sh`) → `[PASS]`

2. **`docs/evidence/prod-live-verify.log` (kiểm chứng trực tiếp trên AWS `us-east-1`):**
   - Cụm `retail-store-prod-eks` (`v1.36.7-eks-609cc31`), VPC `vpc-068c09b33768c8d2d`, `6/6` nodes `Ready` (`MAX_PODS = 17`).
   - PSS `restricted` từ chối `privileged: true`; drain toàn bộ App nodes `us-east-1a` chuyển `12/12` pods `retail-store` sang `us-east-1b` trong `95s` (`HTTP 200`).
   - Loki API trả log thật `namespace=retail-store`; HTTPS TLS 1.3 (`TLS_AES_128_GCM_SHA256`, `HTTP 301` -> `200`, ACM valid); WAFv2 chặn `SQLi=403, XSS=403, LFI=403`.
   - RDS MySQL/PG failover (`73s`/`77s`), Valkey failover đảo `primary`/`replica` giữa `us-east-1a` và `us-east-1b`, `nslookup` 5 Interface Endpoints trả `10.0.x.x`, HPA `ui` scale-out `2 -> 6`.

### Phụ lục B: Cây thư mục dự án và bảng cấu hình Production (`iac/envs/prod.tfvars`)

```text
.
├── .github/workflows/ci.yml        # CI kiểm tra Terraform, kubeconform, Helm Loki/Alloy, Trivy, bash -n
├── .trivyignore                    # Ghi rõ lý do từng mã ngoại lệ (AWS-0040, AWS-0041)
├── iac/
│   ├── 00-bootstrap/               # S3 remote state bucket + KMS
│   ├── 01-network/                 # VPC 10.0.0.0/16, 6 subnets, 2 NAT GW, Endpoints, Flow Logs (30d)
│   ├── 02-security-edge/           # KMS (eks, data), WAFv2, 5 Private ECR (toggle), ACM TLS 1.3 (ClouDNS / Route 53)
│   ├── 03-data/                    # RDS MySQL/PG Multi-AZ, Valkey 7.2 Multi-AZ, DynamoDB, SQS+DLQ, Secrets Manager
│   ├── 04-eks/                     # EKS 1.36, Access Entries, System & app-a/app-b (maxPods 110), Pod Identity, Loki S3
│   ├── 05-platform-addons/         # StorageClass gp3 + Helm ArgoCD + Root Application
│   └── envs/prod.tfvars            # Cấu hình Production (`us-east-1`, Pay-as-you-go HA)
├── gitops/
│   ├── bootstrap/                  # ArgoCD Applications theo sync-wave (1..3, gồm cluster-autoscaler, app-loki, app-alloy)
│   ├── infrastructure/             # ClusterSecretStore, Karpenter NodePool/EC2NodeClass & observability values (Loki, Alloy)
│   └── apps/retail-store/          # 5 microservices v1.6.3, ESO, HPA (5/5), PDB, NetworkPolicy, Ingress TLS 1.3
├── scripts/                        # 00-preflight-check.sh, 01-validate-all.sh, 02-ha-test-suite.sh, 03-print-dns-records.sh, 99-safe-destroy.sh
├── docs/evidence/                  # static-validation-prod.log, prod-live-verify.log, prod-destroy.log
├── .gitignore                      # Loại trừ .env*, *.tfstate*, *.pem, *.key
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
| `eks_cluster_version` | `1.36` (vận hành thực tế `v1.36.7-eks-609cc31`) |
| `flow_log_retention_days` / `control_plane_log_retention_days` | `30` / `30` |
