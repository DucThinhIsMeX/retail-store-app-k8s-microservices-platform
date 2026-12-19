output "eks_kms_key_arn" {
  description = "KMS key ARN for EKS secrets encryption"
  value       = aws_kms_key.eks.arn
}

output "data_kms_key_arn" {
  description = "KMS key ARN for data services (RDS, Valkey, DynamoDB, SQS, S3)"
  value       = aws_kms_key.data.arn
}

output "waf_web_acl_arn" {
  description = "AWS WAFv2 WebACL ARN for ALB (empty if disabled)"
  value       = var.enable_waf ? aws_wafv2_web_acl.alb[0].arn : ""
}

output "acm_certificate_arn" {
  description = "ACM Certificate ARN (empty if domain_name is not configured)"
  value       = local.has_domain ? aws_acm_certificate_validation.alb[0].certificate_arn : ""
}

output "ecr_repository_urls" {
  description = "Map of service name to ECR repository URL"
  value       = { for k, v in aws_ecr_repository.microservices : k => v.repository_url }
}
