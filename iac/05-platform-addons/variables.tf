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

variable "gitops_repo_url" {
  description = "Git repository URL for ArgoCD App-of-Apps"
  type        = string
  default     = "https://github.com/DucThinhIsMeX/plane-k8s-microservices-platform.git"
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
