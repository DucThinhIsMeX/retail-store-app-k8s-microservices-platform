# --- Helper Assume Role Policy for EKS Pod Identity ---
data "aws_iam_policy_document" "pod_identity_assume" {
  statement {
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["pods.eks.amazonaws.com"]
    }
    actions = ["sts:AssumeRole", "sts:TagSession"]
  }
}

# 1. EBS CSI Driver Pod Identity
resource "aws_iam_role" "ebs_csi" {
  count              = var.use_lab_role ? 0 : 1
  name               = "${local.cluster_name}-ebs-csi-role"
  assume_role_policy = data.aws_iam_policy_document.pod_identity_assume.json
}

resource "aws_iam_role_policy_attachment" "ebs_csi" {
  count      = var.use_lab_role ? 0 : 1
  role       = aws_iam_role.ebs_csi[0].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy"
}

resource "aws_eks_pod_identity_association" "ebs_csi" {
  count           = var.use_lab_role ? 0 : 1
  cluster_name    = aws_eks_cluster.main.name
  namespace       = "kube-system"
  service_account = "ebs-csi-controller-sa"
  role_arn        = aws_iam_role.ebs_csi[0].arn
}

# 2. Carts Microservice -> DynamoDB
resource "aws_iam_role" "carts_pod" {
  count              = var.use_lab_role ? 0 : 1
  name               = "${local.cluster_name}-carts-pod-role"
  assume_role_policy = data.aws_iam_policy_document.pod_identity_assume.json
}

resource "aws_iam_role_policy" "carts_pod" {
  count = var.use_lab_role ? 0 : 1
  name  = "${local.cluster_name}-carts-dynamodb"
  role  = aws_iam_role.carts_pod[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "dynamodb:GetItem",
          "dynamodb:PutItem",
          "dynamodb:UpdateItem",
          "dynamodb:DeleteItem",
          "dynamodb:Query",
          "dynamodb:Scan",
          "dynamodb:BatchGetItem",
          "dynamodb:BatchWriteItem",
          "dynamodb:DescribeTable"
        ]
        Resource = [
          data.terraform_remote_state.data.outputs.dynamodb_carts_table_arn,
          "${data.terraform_remote_state.data.outputs.dynamodb_carts_table_arn}/index/*"
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "kms:Decrypt",
          "kms:Encrypt",
          "kms:GenerateDataKey*"
        ]
        Resource = [local.data_kms_key_arn]
      }
    ]
  })
}

resource "aws_eks_pod_identity_association" "carts" {
  count           = var.use_lab_role ? 0 : 1
  cluster_name    = aws_eks_cluster.main.name
  namespace       = "retail-store"
  service_account = "carts"
  role_arn        = aws_iam_role.carts_pod[0].arn
}

# 3. Orders Microservice -> Amazon SQS
resource "aws_iam_role" "orders_pod" {
  count              = var.use_lab_role ? 0 : 1
  name               = "${local.cluster_name}-orders-pod-role"
  assume_role_policy = data.aws_iam_policy_document.pod_identity_assume.json
}

resource "aws_iam_role_policy" "orders_pod" {
  count = var.use_lab_role ? 0 : 1
  name  = "${local.cluster_name}-orders-sqs"
  role  = aws_iam_role.orders_pod[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "sqs:SendMessage",
          "sqs:ReceiveMessage",
          "sqs:DeleteMessage",
          "sqs:GetQueueAttributes",
          "sqs:GetQueueUrl"
        ]
        Resource = [data.terraform_remote_state.data.outputs.orders_sqs_queue_arn]
      },
      {
        Effect = "Allow"
        Action = [
          "kms:Decrypt",
          "kms:GenerateDataKey*"
        ]
        Resource = [local.data_kms_key_arn]
      }
    ]
  })
}

resource "aws_eks_pod_identity_association" "orders" {
  count           = var.use_lab_role ? 0 : 1
  cluster_name    = aws_eks_cluster.main.name
  namespace       = "retail-store"
  service_account = "orders"
  role_arn        = aws_iam_role.orders_pod[0].arn
}

# 4. External Secrets Operator -> Secrets Manager
resource "aws_iam_role" "eso_pod" {
  count              = var.use_lab_role ? 0 : 1
  name               = "${local.cluster_name}-eso-pod-role"
  assume_role_policy = data.aws_iam_policy_document.pod_identity_assume.json
}

resource "aws_iam_role_policy" "eso_pod" {
  count = var.use_lab_role ? 0 : 1
  name  = "${local.cluster_name}-eso-secretsmanager"
  role  = aws_iam_role.eso_pod[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue",
          "secretsmanager:DescribeSecret"
        ]
        Resource = [
          "arn:aws:secretsmanager:${var.aws_region}:${data.aws_caller_identity.current.account_id}:secret:${local.name_prefix}/*"
        ]
      },
      {
        Effect   = "Allow"
        Action   = ["kms:Decrypt"]
        Resource = [local.data_kms_key_arn]
      }
    ]
  })
}

resource "aws_eks_pod_identity_association" "eso" {
  count           = var.use_lab_role ? 0 : 1
  cluster_name    = aws_eks_cluster.main.name
  namespace       = "external-secrets"
  service_account = "external-secrets"
  role_arn        = aws_iam_role.eso_pod[0].arn
}

# 5. AWS Load Balancer Controller Pod Identity
resource "aws_iam_role" "lbc_pod" {
  count              = var.use_lab_role ? 0 : 1
  name               = "${local.cluster_name}-lbc-pod-role"
  assume_role_policy = data.aws_iam_policy_document.pod_identity_assume.json
}

resource "aws_iam_role_policy" "lbc_pod" {
  count = var.use_lab_role ? 0 : 1
  name  = "${local.cluster_name}-lbc-policy"
  role  = aws_iam_role.lbc_pod[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "iam:CreateServiceLinkedRole",
          "ec2:Describe*",
          "elasticloadbalancing:*",
          "cognito-idp:DescribeUserPoolClient",
          "acm:ListCertificates",
          "acm:DescribeCertificate",
          "wafv2:GetWebACL",
          "wafv2:GetWebACLForResource",
          "wafv2:AssociateWebACL",
          "wafv2:DisassociateWebACL",
          "shield:GetSubscriptionState",
          "shield:DescribeProtection",
          "shield:CreateProtection",
          "shield:DeleteProtection"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "ec2:AuthorizeSecurityGroupIngress",
          "ec2:RevokeSecurityGroupIngress",
          "ec2:CreateSecurityGroup",
          "ec2:DeleteSecurityGroup",
          "ec2:CreateTags",
          "ec2:DeleteTags"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_eks_pod_identity_association" "lbc" {
  count           = var.use_lab_role ? 0 : 1
  cluster_name    = aws_eks_cluster.main.name
  namespace       = "kube-system"
  service_account = "aws-load-balancer-controller"
  role_arn        = aws_iam_role.lbc_pod[0].arn
}

# 6. Karpenter Node Role, Access Entry, SQS Interruption Queue & Controller Pod Identity
resource "aws_iam_role" "karpenter_node" {
  count = var.use_lab_role ? 0 : 1
  name  = "${local.cluster_name}-karpenter-node-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "karpenter_node_worker" {
  count      = var.use_lab_role ? 0 : 1
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
  role       = aws_iam_role.karpenter_node[0].name
}

resource "aws_iam_role_policy_attachment" "karpenter_node_cni" {
  count      = var.use_lab_role ? 0 : 1
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
  role       = aws_iam_role.karpenter_node[0].name
}

resource "aws_iam_role_policy_attachment" "karpenter_node_ecr" {
  count      = var.use_lab_role ? 0 : 1
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
  role       = aws_iam_role.karpenter_node[0].name
}

resource "aws_iam_role_policy_attachment" "karpenter_node_ssm" {
  count      = var.use_lab_role ? 0 : 1
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
  role       = aws_iam_role.karpenter_node[0].name
}

resource "aws_eks_access_entry" "karpenter_node" {
  count         = var.use_lab_role ? 0 : 1
  cluster_name  = aws_eks_cluster.main.name
  principal_arn = aws_iam_role.karpenter_node[0].arn
  type          = "EC2_LINUX"
}

resource "aws_sqs_queue" "karpenter_interruption" {
  name                      = "${local.cluster_name}-karpenter-interruption"
  message_retention_seconds = 300
  sqs_managed_sse_enabled   = true
}

resource "aws_iam_role" "karpenter_controller" {
  count              = var.use_lab_role ? 0 : 1
  name               = "${local.cluster_name}-karpenter-controller-role"
  assume_role_policy = data.aws_iam_policy_document.pod_identity_assume.json
}

resource "aws_iam_role_policy" "karpenter_controller" {
  count = var.use_lab_role ? 0 : 1
  name  = "${local.cluster_name}-karpenter-controller-policy"
  role  = aws_iam_role.karpenter_controller[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ec2:CreateFleet",
          "ec2:CreateLaunchTemplate",
          "ec2:CreateTags",
          "ec2:DeleteLaunchTemplate",
          "ec2:DescribeAvailabilityZones",
          "ec2:DescribeImages",
          "ec2:DescribeInstances",
          "ec2:DescribeInstanceTypeOfferings",
          "ec2:DescribeInstanceTypes",
          "ec2:DescribeLaunchTemplates",
          "ec2:DescribeSecurityGroups",
          "ec2:DescribeSpotPriceHistory",
          "ec2:DescribeSubnets",
          "ec2:RunInstances",
          "ec2:TerminateInstances",
          "pricing:GetProducts",
          "ssm:GetParameter",
          "eks:DescribeCluster"
        ]
        Resource = "*"
      },
      {
        Effect   = "Allow"
        Action   = "iam:PassRole"
        Resource = aws_iam_role.karpenter_node[0].arn
      },
      {
        Effect = "Allow"
        Action = [
          "iam:CreateInstanceProfile",
          "iam:DeleteInstanceProfile",
          "iam:GetInstanceProfile",
          "iam:AddRoleToInstanceProfile",
          "iam:RemoveRoleFromInstanceProfile",
          "iam:TagInstanceProfile"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "sqs:DeleteMessage",
          "sqs:GetQueueAttributes",
          "sqs:GetQueueUrl",
          "sqs:ReceiveMessage"
        ]
        Resource = aws_sqs_queue.karpenter_interruption.arn
      }
    ]
  })
}

resource "aws_eks_pod_identity_association" "karpenter" {
  count           = var.use_lab_role ? 0 : 1
  cluster_name    = aws_eks_cluster.main.name
  namespace       = "karpenter"
  service_account = "karpenter"
  role_arn        = aws_iam_role.karpenter_controller[0].arn
}

# 7. Loki S3 Bucket + Pod Identity (when use_lab_role = true, create Loki S3 bucket via AWS CLI to bypass GetBucketObjectLockConfiguration)
resource "aws_s3_bucket" "loki" {
  count         = var.use_lab_role ? 0 : 1
  bucket        = "${local.name_prefix}-loki-logs-${data.aws_caller_identity.current.account_id}"
  force_destroy = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "loki" {
  count  = var.use_lab_role ? 0 : 1
  bucket = aws_s3_bucket.loki[0].id

  rule {
    apply_server_side_encryption_by_default {
      kms_master_key_id = local.data_kms_key_arn
      sse_algorithm     = "aws:kms"
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_public_access_block" "loki" {
  count                   = var.use_lab_role ? 0 : 1
  bucket                  = aws_s3_bucket.loki[0].id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_policy" "loki_tls_only" {
  count  = var.use_lab_role ? 0 : 1
  bucket = aws_s3_bucket.loki[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "DenyInsecureTransport"
        Effect    = "Deny"
        Principal = "*"
        Action    = "s3:*"
        Resource = [
          aws_s3_bucket.loki[0].arn,
          "${aws_s3_bucket.loki[0].arn}/*"
        ]
        Condition = {
          Bool = {
            "aws:SecureTransport" = "false"
          }
        }
      }
    ]
  })
}

resource "aws_s3_bucket_lifecycle_configuration" "loki" {
  count  = var.use_lab_role ? 0 : 1
  bucket = aws_s3_bucket.loki[0].id

  rule {
    id     = "expire-loki-logs"
    status = "Enabled"

    filter {}

    expiration {
      days = 30
    }
  }
}

resource "aws_iam_role" "loki_pod" {
  count              = var.use_lab_role ? 0 : 1
  name               = "${local.cluster_name}-loki-pod-role"
  assume_role_policy = data.aws_iam_policy_document.pod_identity_assume.json
}

resource "aws_iam_role_policy" "loki_pod" {
  count = var.use_lab_role ? 0 : 1
  name  = "${local.cluster_name}-loki-s3"
  role  = aws_iam_role.loki_pod[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:ListBucket",
          "s3:PutObject",
          "s3:GetObject",
          "s3:DeleteObject"
        ]
        Resource = [
          "arn:aws:s3:::${local.name_prefix}-loki-logs-${data.aws_caller_identity.current.account_id}",
          "arn:aws:s3:::${local.name_prefix}-loki-logs-${data.aws_caller_identity.current.account_id}/*"
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "kms:Decrypt",
          "kms:Encrypt",
          "kms:GenerateDataKey*"
        ]
        Resource = [local.data_kms_key_arn]
      }
    ]
  })
}

resource "aws_eks_pod_identity_association" "loki" {
  count           = var.use_lab_role ? 0 : 1
  cluster_name    = aws_eks_cluster.main.name
  namespace       = "monitoring"
  service_account = "loki"
  role_arn        = aws_iam_role.loki_pod[0].arn
}
