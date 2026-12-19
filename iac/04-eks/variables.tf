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

variable "eks_cluster_version" {
  description = "Amazon EKS Kubernetes version (verify Standard Support in ap-southeast-1 before apply)"
  type        = string
  default     = "1.36"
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

variable "control_plane_log_retention_days" {
  description = "CloudWatch log retention in days for EKS control plane logs"
  type        = number
  default     = 14
}

variable "use_lab_role" {
  description = "Use pre-existing IAM LabRole (for AWS Academy Learner Lab)"
  type        = bool
  default     = false
}

variable "lab_role_arn" {
  description = "ARN of pre-existing IAM LabRole when use_lab_role is true"
  type        = string
  default     = ""
}
