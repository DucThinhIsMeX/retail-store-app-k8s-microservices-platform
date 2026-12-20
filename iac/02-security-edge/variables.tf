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
  description = "Optional domain name for ACM TLS certificate (leave empty for HTTP lab mode)"
  type        = string
  default     = ""
}

variable "certificate_arn" {
  description = "Existing ACM Certificate ARN (when set, skips creating a new ACM certificate)"
  type        = string
  default     = ""
}

variable "create_route53_zone" {
  description = "Create a new Route 53 Hosted Zone and auto-validate ACM DNS records (false = external DNS, zero Hosted Zone fee)"
  type        = bool
  default     = false
}

variable "route53_zone_name" {
  description = "Optional Route 53 hosted zone name (used only if create_route53_zone = true or referencing an existing hosted zone)"
  type        = string
  default     = ""
}
