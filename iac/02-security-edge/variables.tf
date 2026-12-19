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

variable "enable_private_ecr" {
  description = "Create 5 private ECR repositories for retail-store microservices"
  type        = bool
  default     = true
}

variable "enable_waf" {
  description = "Create AWS WAFv2 WebACL for Application Load Balancer"
  type        = bool
  default     = true
}

variable "waf_rate_limit" {
  description = "WAF rate-based rule limit (requests per 5-minute period per IP)"
  type        = number
  default     = 2000
}

variable "domain_name" {
  description = "Optional domain name for ACM TLS certificate & Route 53 (leave empty for HTTP lab mode)"
  type        = string
  default     = ""
}

variable "route53_zone_name" {
  description = "Route 53 hosted zone name (required if domain_name is set)"
  type        = string
  default     = ""
}
