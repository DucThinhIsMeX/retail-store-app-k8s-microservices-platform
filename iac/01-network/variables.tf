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

variable "vpc_cidr" {
  description = "VPC CIDR block"
  type        = string
  default     = "10.0.0.0/16"
}

variable "availability_zones" {
  description = "List of 2 Availability Zones"
  type        = list(string)
  default     = ["ap-southeast-1a", "ap-southeast-1b"]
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
  description = "Use a single NAT Gateway (true for dev cost-saving, false for 2-AZ HA prod)"
  type        = bool
  default     = true
}

variable "enable_interface_endpoints" {
  description = "Create VPC Interface Endpoints (ecr.api, ecr.dkr, sts, secretsmanager, sqs)"
  type        = bool
  default     = false
}

variable "flow_log_retention_days" {
  description = "CloudWatch Log Group retention in days for VPC Flow Logs"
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
