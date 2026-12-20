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
  description = "ACM Certificate ARN (supplied via certificate_arn, validated via Route 53, or created for external DNS validation)"
  value       = local.has_certificate_arn ? trimspace(var.certificate_arn) : (local.auto_validate_r53_acm ? aws_acm_certificate_validation.alb[0].certificate_arn : (local.should_create_acm ? aws_acm_certificate.alb[0].arn : ""))
}

output "acm_validation_records" {
  description = "DNS CNAME records to add in external DNS when create_route53_zone = false"
  value = local.should_create_acm ? {
    for dvo in aws_acm_certificate.alb[0].domain_validation_options : dvo.domain_name => {
      name  = dvo.resource_record_name
      type  = dvo.resource_record_type
      value = dvo.resource_record_value
    }
  } : {}
}

output "route53_zone_id" {
  description = "Route 53 Hosted Zone ID if created or looked up (empty when using external DNS)"
  value       = local.effective_r53_zone_id
}

output "route53_name_servers" {
  description = "Route 53 name servers when create_route53_zone = true"
  value       = local.create_r53_zone ? aws_route53_zone.main[0].name_servers : []
}

output "ecr_repository_urls" {
  description = "Map of service name to ECR repository URL"
  value       = { for k, v in aws_ecr_repository.microservices : k => v.repository_url }
}
