# AWS Academy Learner Lab configuration (us-east-1 + LabRole)
aws_region         = "us-east-1"
availability_zones = ["us-east-1a", "us-east-1b"]
project_name       = "retail-store"
environment        = "dev"

# Use pre-existing AWS Academy LabRole
use_lab_role = true
lab_role_arn = "arn:aws:iam::302913438297:role/LabRole"

# Network (01-network)
single_nat_gateway         = true
enable_interface_endpoints = false
flow_log_retention_days    = 14

# Security & Edge (02-security-edge)
enable_private_ecr = false
enable_waf         = true
domain_name        = ""
route53_zone_name  = ""

# Data & Messaging (03-data)
rds_multi_az                      = false
rds_instance_class                = "db.t4g.micro"
rds_allocated_storage             = 20
valkey_node_type                  = "cache.t4g.micro"
valkey_num_cache_clusters         = 1
valkey_multi_az_enabled           = false
valkey_automatic_failover_enabled = false

# EKS (04-eks)
eks_cluster_version              = "1.36"
eks_node_instance_types          = ["t3.medium"]
eks_node_desired_size            = 2
eks_node_min_size                = 2
eks_node_max_size                = 3
control_plane_log_retention_days = 14
