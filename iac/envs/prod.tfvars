# Production HA configuration (us-east-1 live execution profile)
aws_region         = "us-east-1"
availability_zones = ["us-east-1a", "us-east-1b"]
project_name       = "retail-store"
environment        = "prod"

# Pre-existing IAM Role (when use_lab_role = true; empty string auto-resolves arn:aws:iam::<ACCOUNT_ID>:role/LabRole)
use_lab_role = true
lab_role_arn = ""

# Network (01-network)
single_nat_gateway         = false
enable_interface_endpoints = true
flow_log_retention_days    = 30

# Security & Edge (02-security-edge)
enable_private_ecr  = false
enable_waf          = true
domain_name         = "app.retail-store-project.cloud-ip.cc"
certificate_arn     = ""
create_route53_zone = false
route53_zone_name   = ""

# Data & Messaging (03-data)
rds_multi_az                      = true
rds_instance_class                = "db.t4g.small"
rds_allocated_storage             = 20
valkey_node_type                  = "cache.t4g.small"
valkey_num_cache_clusters         = 2
valkey_multi_az_enabled           = true
valkey_automatic_failover_enabled = true

# EKS (04-eks): System 2x t3.medium fixed + App per-AZ (app-a & app-b: 2..3 each => 6..8 total cluster nodes)
eks_cluster_version              = "1.36"
eks_node_instance_types          = ["t3.medium"]
eks_node_desired_size            = 2
eks_node_min_size                = 2
eks_node_max_size                = 2
enable_app_node_group            = true
app_node_instance_types          = ["t3.medium"]
app_az_node_desired_size         = 2
app_az_node_min_size             = 2
app_az_node_max_size             = 3
control_plane_log_retention_days = 30
