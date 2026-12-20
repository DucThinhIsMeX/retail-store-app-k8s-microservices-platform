locals {
  name_prefix            = "${var.project_name}-${var.environment}"
  cluster_name           = "${local.name_prefix}-eks"
  vpc_id                 = data.terraform_remote_state.network.outputs.vpc_id
  private_app_subnet_ids = data.terraform_remote_state.network.outputs.private_app_subnet_ids
  eks_kms_key_arn        = data.terraform_remote_state.security.outputs.eks_kms_key_arn
  data_kms_key_arn       = data.terraform_remote_state.security.outputs.data_kms_key_arn
  admin_principal_arn    = trimspace(var.cluster_admin_arn) != "" ? var.cluster_admin_arn : data.aws_caller_identity.current.arn
  effective_lab_role_arn = trimspace(var.lab_role_arn) != "" ? var.lab_role_arn : "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/LabRole"
}

data "aws_caller_identity" "current" {}

data "terraform_remote_state" "network" {
  backend = "s3"
  config = {
    bucket = var.state_bucket
    key    = "${var.environment}/01-network/terraform.tfstate"
    region = var.aws_region
  }
}

data "terraform_remote_state" "security" {
  backend = "s3"
  config = {
    bucket = var.state_bucket
    key    = "${var.environment}/02-security-edge/terraform.tfstate"
    region = var.aws_region
  }
}

data "terraform_remote_state" "data" {
  backend = "s3"
  config = {
    bucket = var.state_bucket
    key    = "${var.environment}/03-data/terraform.tfstate"
    region = var.aws_region
  }
}

# --- EKS Control Plane Log Group ---
resource "aws_cloudwatch_log_group" "eks_control_plane" {
  name              = "/aws/eks/${local.cluster_name}/cluster"
  retention_in_days = var.control_plane_log_retention_days
}

# --- EKS Cluster IAM Role ---
resource "aws_iam_role" "eks_cluster" {
  count = var.use_lab_role ? 0 : 1
  name  = "${local.cluster_name}-cluster-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "eks.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "eks_cluster_policy" {
  count      = var.use_lab_role ? 0 : 1
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
  role       = aws_iam_role.eks_cluster[0].name
}

# --- EKS Cluster ---
resource "aws_eks_cluster" "main" {
  name     = local.cluster_name
  version  = var.eks_cluster_version
  role_arn = var.use_lab_role ? local.effective_lab_role_arn : aws_iam_role.eks_cluster[0].arn

  vpc_config {
    subnet_ids              = local.private_app_subnet_ids
    endpoint_private_access = true
    endpoint_public_access  = true
    public_access_cidrs     = var.eks_public_access_cidrs
  }

  access_config {
    authentication_mode                         = "API"
    bootstrap_cluster_creator_admin_permissions = var.use_lab_role
  }

  encryption_config {
    provider {
      key_arn = local.eks_kms_key_arn
    }
    resources = ["secrets"]
  }

  enabled_cluster_log_types = [
    "api",
    "audit",
    "authenticator",
    "controllerManager",
    "scheduler"
  ]

  depends_on = [
    aws_iam_role_policy_attachment.eks_cluster_policy,
    aws_cloudwatch_log_group.eks_control_plane
  ]

  tags = {
    Name = local.cluster_name
  }
}

# Tag cluster primary security group for Karpenter discovery
resource "aws_ec2_tag" "cluster_sg_karpenter" {
  resource_id = aws_eks_cluster.main.vpc_config[0].cluster_security_group_id
  key         = "karpenter.sh/discovery"
  value       = local.cluster_name
}

# --- EKS Access Entries (API mode) ---
resource "aws_eks_access_entry" "admin" {
  count         = var.use_lab_role ? 0 : 1
  cluster_name  = aws_eks_cluster.main.name
  principal_arn = local.admin_principal_arn
  type          = "STANDARD"
}

resource "aws_eks_access_policy_association" "admin" {
  count         = var.use_lab_role ? 0 : 1
  cluster_name  = aws_eks_cluster.main.name
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
  principal_arn = local.admin_principal_arn

  access_scope {
    type = "cluster"
  }

  depends_on = [aws_eks_access_entry.admin]
}

# --- System Managed Node Group (2 AZ On-Demand, Tainted for Critical Add-ons) ---
resource "aws_iam_role" "system_nodes" {
  count = var.use_lab_role ? 0 : 1
  name  = "${local.cluster_name}-system-node-role"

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

resource "aws_iam_role_policy_attachment" "system_node_worker" {
  count      = var.use_lab_role ? 0 : 1
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
  role       = aws_iam_role.system_nodes[0].name
}

resource "aws_iam_role_policy_attachment" "system_node_cni" {
  count      = var.use_lab_role ? 0 : 1
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
  role       = aws_iam_role.system_nodes[0].name
}

resource "aws_iam_role_policy_attachment" "system_node_ecr" {
  count      = var.use_lab_role ? 0 : 1
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
  role       = aws_iam_role.system_nodes[0].name
}

resource "aws_launch_template" "system_nodes" {
  name_prefix = "${local.name_prefix}-system-"

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = var.use_lab_role ? 2 : 1
  }
}

resource "aws_eks_node_group" "system" {
  cluster_name    = aws_eks_cluster.main.name
  node_group_name = "${local.name_prefix}-system"
  node_role_arn   = var.use_lab_role ? local.effective_lab_role_arn : aws_iam_role.system_nodes[0].arn
  subnet_ids      = local.private_app_subnet_ids
  ami_type        = "AL2023_x86_64_STANDARD"
  capacity_type   = "ON_DEMAND"
  instance_types  = var.eks_node_instance_types

  launch_template {
    id      = aws_launch_template.system_nodes.id
    version = aws_launch_template.system_nodes.latest_version
  }

  scaling_config {
    desired_size = var.eks_node_desired_size
    min_size     = var.eks_node_min_size
    max_size     = var.eks_node_max_size
  }

  update_config {
    max_unavailable = 1
  }

  taint {
    key    = "CriticalAddonsOnly"
    value  = "true"
    effect = "NO_SCHEDULE"
  }

  labels = {
    role = "system"
  }

  depends_on = [
    aws_iam_role_policy_attachment.system_node_worker,
    aws_iam_role_policy_attachment.system_node_cni,
    aws_iam_role_policy_attachment.system_node_ecr
  ]
}

# --- App Managed Node Groups (Split by AZ for Cluster Autoscaler: app-a & app-b) ---
# Verify ASG auto-discovery tags propagated by EKS after apply:
#   aws autoscaling describe-auto-scaling-groups --region us-east-1 \
#     --query "AutoScalingGroups[?contains(Tags[?Key=='eks:cluster-name'].Value, '${local.cluster_name}')].{Name:AutoScalingGroupName,Min:MinSize,Max:MaxSize,Tags:Tags[?starts_with(Key,'k8s.io/cluster-autoscaler')]}"
resource "aws_launch_template" "app_nodes" {
  count       = (var.enable_app_node_group || var.use_lab_role) ? 1 : 0
  name_prefix = "${local.name_prefix}-app-"

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = var.use_lab_role ? 2 : 1
  }

  user_data = base64encode(<<-EOF
MIME-Version: 1.0
Content-Type: multipart/mixed; boundary="BOUNDARY"

--BOUNDARY
Content-Type: application/node.eks.aws

---
apiVersion: node.eks.aws/v1alpha1
kind: NodeConfig
spec:
  kubelet:
    config:
      maxPods: 110

--BOUNDARY--
EOF
  )
}

resource "aws_eks_node_group" "app_a" {
  count           = (var.enable_app_node_group || var.use_lab_role) ? 1 : 0
  cluster_name    = aws_eks_cluster.main.name
  node_group_name = "${local.name_prefix}-app-a"
  node_role_arn   = var.use_lab_role ? local.effective_lab_role_arn : aws_iam_role.system_nodes[0].arn
  subnet_ids      = [local.private_app_subnet_ids[0]]
  ami_type        = "AL2023_x86_64_STANDARD"
  capacity_type   = "ON_DEMAND"
  instance_types  = var.app_node_instance_types

  launch_template {
    id      = aws_launch_template.app_nodes[0].id
    version = aws_launch_template.app_nodes[0].latest_version
  }

  scaling_config {
    desired_size = var.app_az_node_desired_size
    min_size     = var.app_az_node_min_size
    max_size     = var.app_az_node_max_size
  }

  update_config {
    max_unavailable = 1
  }

  labels = {
    workload = "app"
  }

  tags = {
    "k8s.io/cluster-autoscaler/enabled"               = "true"
    "k8s.io/cluster-autoscaler/${local.cluster_name}" = "owned"
  }

  lifecycle {
    ignore_changes = [scaling_config[0].desired_size]
  }

  depends_on = [
    aws_iam_role_policy_attachment.system_node_worker,
    aws_iam_role_policy_attachment.system_node_cni,
    aws_iam_role_policy_attachment.system_node_ecr
  ]
}

resource "aws_eks_node_group" "app_b" {
  count           = (var.enable_app_node_group || var.use_lab_role) ? 1 : 0
  cluster_name    = aws_eks_cluster.main.name
  node_group_name = "${local.name_prefix}-app-b"
  node_role_arn   = var.use_lab_role ? local.effective_lab_role_arn : aws_iam_role.system_nodes[0].arn
  subnet_ids      = [local.private_app_subnet_ids[1]]
  ami_type        = "AL2023_x86_64_STANDARD"
  capacity_type   = "ON_DEMAND"
  instance_types  = var.app_node_instance_types

  launch_template {
    id      = aws_launch_template.app_nodes[0].id
    version = aws_launch_template.app_nodes[0].latest_version
  }

  scaling_config {
    desired_size = var.app_az_node_desired_size
    min_size     = var.app_az_node_min_size
    max_size     = var.app_az_node_max_size
  }

  update_config {
    max_unavailable = 1
  }

  labels = {
    workload = "app"
  }

  tags = {
    "k8s.io/cluster-autoscaler/enabled"               = "true"
    "k8s.io/cluster-autoscaler/${local.cluster_name}" = "owned"
  }

  lifecycle {
    ignore_changes = [scaling_config[0].desired_size]
  }

  depends_on = [
    aws_iam_role_policy_attachment.system_node_worker,
    aws_iam_role_policy_attachment.system_node_cni,
    aws_iam_role_policy_attachment.system_node_ecr
  ]
}

# --- Core EKS Add-ons ---
resource "aws_eks_addon" "eks_pod_identity_agent" {
  cluster_name                = aws_eks_cluster.main.name
  addon_name                  = "eks-pod-identity-agent"
  resolve_conflicts_on_update = "OVERWRITE"
}

resource "aws_eks_addon" "vpc_cni" {
  cluster_name                = aws_eks_cluster.main.name
  addon_name                  = "vpc-cni"
  resolve_conflicts_on_update = "OVERWRITE"

  configuration_values = jsonencode({
    enableNetworkPolicy = "true"
    env = {
      ENABLE_PREFIX_DELEGATION = "true"
      WARM_PREFIX_TARGET       = "1"
    }
  })

  depends_on = [aws_eks_node_group.system]
}

resource "aws_eks_addon" "kube_proxy" {
  cluster_name                = aws_eks_cluster.main.name
  addon_name                  = "kube-proxy"
  resolve_conflicts_on_update = "OVERWRITE"

  depends_on = [aws_eks_node_group.system]
}

resource "aws_eks_addon" "coredns" {
  cluster_name                = aws_eks_cluster.main.name
  addon_name                  = "coredns"
  resolve_conflicts_on_update = "OVERWRITE"

  configuration_values = jsonencode({
    replicaCount = 2
    topologySpreadConstraints = [
      {
        maxSkew           = 1
        topologyKey       = "topology.kubernetes.io/zone"
        whenUnsatisfiable = "DoNotSchedule"
        labelSelector = {
          matchLabels = {
            "k8s-app" = "kube-dns"
          }
        }
      }
    ]
  })

  depends_on = [aws_eks_node_group.system, aws_eks_addon.vpc_cni]
}

resource "aws_eks_addon" "ebs_csi_driver" {
  cluster_name                = aws_eks_cluster.main.name
  addon_name                  = "aws-ebs-csi-driver"
  resolve_conflicts_on_update = "OVERWRITE"

  depends_on = [
    aws_eks_node_group.system,
    aws_eks_addon.eks_pod_identity_agent,
    aws_eks_pod_identity_association.ebs_csi
  ]
}
