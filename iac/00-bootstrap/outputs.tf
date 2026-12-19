output "state_bucket_name" {
  description = "S3 bucket name for Terraform remote state"
  value       = aws_s3_bucket.tfstate.id
}

output "state_bucket_arn" {
  description = "S3 bucket ARN for Terraform remote state"
  value       = aws_s3_bucket.tfstate.arn
}

output "state_kms_key_arn" {
  description = "KMS key ARN used to encrypt Terraform remote state"
  value       = aws_kms_key.tfstate.arn
}
