# 2-AZ High-Availability Production configuration (ap-southeast-1)
aws_region   = "ap-southeast-1"
project_name = "retail-store"
environment  = "prod"

# Network (01-network)
single_nat_gateway         = false
enable_interface_endpoints = true
flow_log_retention_days    = 30

# Security & Edge (02-security-edge)
enable_private_ecr = true
enable_waf         = true
domain_name        = ""
route53_zone_name  = ""

# Data & Messaging (03-data)
rds_multi_az                      = true
rds_instance_class                = "db.t4g.small"
rds_allocated_storage             = 20
valkey_node_type                  = "cache.t4g.small"
valkey_num_cache_clusters         = 2
valkey_multi_az_enabled           = true
valkey_automatic_failover_enabled = true

# EKS (04-eks)
eks_cluster_version              = "1.36"
eks_node_instance_types          = ["t3.medium"]
eks_node_desired_size            = 2
eks_node_min_size                = 2
eks_node_max_size                = 4
control_plane_log_retention_days = 30
