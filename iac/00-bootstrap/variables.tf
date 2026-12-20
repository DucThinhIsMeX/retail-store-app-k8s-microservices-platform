variable "aws_region" {
  description = "AWS region for the remote state bucket"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Project name prefix"
  type        = string
  default     = "retail-store"
}

variable "environment" {
  description = "Deployment environment name (Production)"
  type        = string
  default     = "prod"
}
