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

variable "vpc_cidr" {
  description = "VPC CIDR block"
  type        = string
  default     = "10.0.0.0/16"
}

variable "availability_zones" {
  description = "List of 2 Availability Zones (default us-east-1; override for ap-southeast-1)"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]
}

variable "public_subnet_cidrs" {
  description = "Public subnet CIDRs (/20 per AZ)"
  type        = list(string)
  default     = ["10.0.0.0/20", "10.0.16.0/20"]
}

variable "private_app_subnet_cidrs" {
  description = "Private App subnet CIDRs (/19 per AZ)"
  type        = list(string)
  default     = ["10.0.32.0/19", "10.0.64.0/19"]
}

variable "isolated_data_subnet_cidrs" {
  description = "Isolated Data subnet CIDRs (/20 per AZ)"
  type        = list(string)
  default     = ["10.0.96.0/20", "10.0.112.0/20"]
}

variable "single_nat_gateway" {
  description = "Use a single NAT Gateway (false = 2 NAT Gateways across 2 AZs for Production HA)"
  type        = bool
  default     = false
}

variable "enable_interface_endpoints" {
  description = "Create VPC Interface Endpoints (ecr.api, ecr.dkr, sts, secretsmanager, sqs)"
  type        = bool
  default     = true
}

variable "flow_log_retention_days" {
  description = "CloudWatch Log Group retention in days for VPC Flow Logs"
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
