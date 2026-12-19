variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-southeast-1"
}

variable "project_name" {
  description = "Project name prefix"
  type        = string
  default     = "retail-store"
}

variable "environment" {
  description = "Environment name (dev or prod)"
  type        = string
  default     = "dev"
}

variable "state_bucket" {
  description = "S3 bucket name for Terraform remote state"
  type        = string
}

variable "rds_multi_az" {
  description = "Enable Multi-AZ for RDS MySQL and PostgreSQL"
  type        = bool
  default     = false
}

variable "rds_instance_class" {
  description = "RDS instance class"
  type        = string
  default     = "db.t4g.micro"
}

variable "rds_allocated_storage" {
  description = "Allocated storage in GB for RDS instances"
  type        = number
  default     = 20
}

variable "valkey_node_type" {
  description = "ElastiCache for Valkey node type"
  type        = string
  default     = "cache.t4g.micro"
}

variable "valkey_num_cache_clusters" {
  description = "Number of cache nodes in Valkey replication group (1 for dev, 2 for 2-AZ HA prod)"
  type        = number
  default     = 1
}

variable "valkey_multi_az_enabled" {
  description = "Enable Multi-AZ for ElastiCache for Valkey"
  type        = bool
  default     = false
}

variable "valkey_automatic_failover_enabled" {
  description = "Enable automatic failover for ElastiCache for Valkey"
  type        = bool
  default     = false
}
