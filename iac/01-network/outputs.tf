output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.main.id
}

output "vpc_cidr" {
  description = "VPC CIDR block"
  value       = aws_vpc.main.cidr_block
}

output "public_subnet_ids" {
  description = "Public subnet IDs"
  value       = aws_subnet.public[*].id
}

output "private_app_subnet_ids" {
  description = "Private App subnet IDs"
  value       = aws_subnet.private_app[*].id
}

output "isolated_data_subnet_ids" {
  description = "Isolated Data subnet IDs"
  value       = aws_subnet.isolated_data[*].id
}

output "cluster_name" {
  description = "Expected EKS cluster name for subnet tags"
  value       = local.cluster_name
}
