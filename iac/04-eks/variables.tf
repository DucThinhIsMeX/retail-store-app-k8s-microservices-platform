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
  description = "Maximum number of System nodes"
  type        = number
  default     = 3
}

variable "enable_app_node_group" {
  description = "Create App Managed Node Group (4x t3.medium, 2 per AZ)"
  type        = bool
  default     = false
}

variable "app_node_instance_types" {
  description = "Instance types for App Managed Node Group"
  type        = list(string)
  default     = ["t3.medium"]
}

variable "app_node_desired_size" {
  description = "Desired number of App nodes (2 per AZ across 2 AZs)"
  type        = number
  default     = 4
}

variable "app_node_min_size" {
  description = "Minimum number of App nodes"
  type        = number
  default     = 4
}

variable "app_node_max_size" {
  description = "Maximum number of App nodes"
  type        = number
  default     = 6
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
