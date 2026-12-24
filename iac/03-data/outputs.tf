output "catalog_db_endpoint" {
  description = "RDS MySQL endpoint for catalog"
  value       = aws_db_instance.catalog.endpoint
}

output "orders_db_endpoint" {
  description = "RDS PostgreSQL endpoint for orders"
  value       = aws_db_instance.orders.endpoint
}

output "orders_sqs_queue_url" {
  description = "SQS queue URL for orders"
  value       = aws_sqs_queue.orders.url
}

output "orders_sqs_queue_arn" {
  description = "SQS queue ARN for orders"
  value       = aws_sqs_queue.orders.arn
}

output "orders_sqs_dlq_arn" {
  description = "SQS DLQ ARN for orders"
  value       = aws_sqs_queue.orders_dlq.arn
}

output "valkey_primary_endpoint" {
  description = "ElastiCache for Valkey primary endpoint"
  value       = aws_elasticache_replication_group.checkout.primary_endpoint_address
}

output "dynamodb_carts_table_name" {
  description = "DynamoDB table name for carts"
  value       = aws_dynamodb_table.carts.name
}

output "dynamodb_carts_table_arn" {
  description = "DynamoDB table ARN for carts"
  value       = aws_dynamodb_table.carts.arn
}

output "catalog_db_secret_arn" {
  description = "Secrets Manager ARN for catalog DB"
  value       = aws_secretsmanager_secret.catalog_db.arn
}

output "orders_db_secret_arn" {
  description = "Secrets Manager ARN for orders DB"
  value       = aws_secretsmanager_secret.orders_db.arn
}

output "checkout_valkey_secret_arn" {
  description = "Secrets Manager ARN for checkout Valkey"
  value       = aws_secretsmanager_secret.checkout_valkey.arn
}

output "grafana_db_secret_arn" {
  description = "Secrets Manager ARN for Grafana PostgreSQL database credentials"
  value       = aws_secretsmanager_secret.grafana_db.arn
}
