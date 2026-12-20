variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Project name prefix"
  type        = string
  default     = "retail-store"
}

variable "environment" {
  description = "Deployment environment name"
  type        = string
  default     = "prod"
}

variable "state_bucket" {
  description = "S3 bucket name for Terraform remote state"
  type        = string
}

variable "eks_cluster_version" {
  description = "Amazon EKS Kubernetes version"
  type        = string
  default     = "1.36"
}

variable "eks_public_access_cidrs" {
  description = "CIDR blocks allowed to reach the public EKS API server endpoint"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "cluster_admin_arn" {
  description = "Optional IAM principal ARN for EKS Cluster Admin access entry (defaults to caller identity)"
  type        = string
  default     = ""
}

variable "eks_node_instance_types" {
  description = "Instance types for System Managed Node Group"
  type        = list(string)
  default     = ["t3.medium"]
}

variable "eks_node_desired_size" {
  description = "Desired number of System nodes"
  type        = number
  default     = 2
}

variable "eks_node_min_size" {
  description = "Minimum number of System nodes"
  type        = number
  default     = 2
}

variable "eks_node_max_size" {
  description = "Maximum number of System nodes (fixed at 2 across 2 AZs)"
  type        = number
  default     = 2
}

variable "enable_app_node_group" {
  description = "Create per-AZ App Managed Node Groups (app-a & app-b, 4..6x t3.medium)"
  type        = bool
  default     = false
}

variable "app_node_instance_types" {
  description = "Instance types for App Managed Node Groups"
  type        = list(string)
  default     = ["t3.medium"]
}

variable "app_az_node_desired_size" {
  description = "Initial desired App nodes per AZ (2 per AZ = 4 total)"
  type        = number
  default     = 2
}

variable "app_az_node_min_size" {
  description = "Minimum App nodes per AZ (2 per AZ = 4 total)"
  type        = number
  default     = 2
}

variable "app_az_node_max_size" {
  description = "Maximum App nodes per AZ (3 per AZ = 6 total; cluster max 8 EC2)"
  type        = number
  default     = 3
}

variable "control_plane_log_retention_days" {
  description = "CloudWatch log retention in days for EKS control plane logs"
  type        = number
  default     = 30
}

variable "use_lab_role" {
  description = "Use pre-existing IAM role for restricted accounts"
  type        = bool
  default     = false
}

variable "lab_role_arn" {
  description = "ARN of pre-existing IAM role when use_lab_role is true"
  type        = string
  default     = ""
}
