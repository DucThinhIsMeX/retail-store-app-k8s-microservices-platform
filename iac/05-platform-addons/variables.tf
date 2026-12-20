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
  description = "Deployment environment name (Production)"
  type        = string
  default     = "prod"
}

variable "state_bucket" {
  description = "S3 bucket name for Terraform remote state"
  type        = string
}

variable "gitops_repo_url" {
  description = "Git repository URL for ArgoCD App-of-Apps"
  type        = string
  default     = "https://github.com/DucThinhIsMeX/retail-store-app-k8s-microservices-platform.git"
}

variable "gitops_target_revision" {
  description = "Git branch or tag for ArgoCD"
  type        = string
  default     = "main"
}

variable "argocd_chart_version" {
  description = "ArgoCD Helm chart version"
  type        = string
  default     = "7.7.16"
}
