locals {
  name_prefix = "${var.project_name}-${var.environment}"

  vpc_id                   = data.terraform_remote_state.network.outputs.vpc_id
  isolated_data_subnet_ids = data.terraform_remote_state.network.outputs.isolated_data_subnet_ids
  private_app_subnet_cidrs = ["10.0.32.0/19", "10.0.64.0/19"]
  data_kms_key_arn         = data.terraform_remote_state.security.outputs.data_kms_key_arn
}

data "terraform_remote_state" "network" {
  backend = "s3"
  config = {
    bucket = var.state_bucket
    key    = "${var.environment}/01-network/terraform.tfstate"
    region = var.aws_region
  }
}

data "terraform_remote_state" "security" {
  backend = "s3"
  config = {
    bucket = var.state_bucket
    key    = "${var.environment}/02-security-edge/terraform.tfstate"
    region = var.aws_region
  }
}

# --- Subnet Groups (Isolated Data Subnets) ---
resource "aws_db_subnet_group" "data" {
  name        = "${local.name_prefix}-db-subnet-group"
  description = "Isolated data subnets for RDS MySQL and PostgreSQL"
  subnet_ids  = local.isolated_data_subnet_ids

  tags = {
    Name = "${local.name_prefix}-db-subnet-group"
  }
}

resource "aws_elasticache_subnet_group" "valkey" {
  name        = "${local.name_prefix}-valkey-subnet-group"
  description = "Isolated data subnets for ElastiCache for Valkey"
  subnet_ids  = local.isolated_data_subnet_ids
}

# --- Security Groups (Least-Privilege from Private App Subnets) ---
resource "aws_security_group" "mysql" {
  name        = "${local.name_prefix}-catalog-mysql-sg"
  description = "Allow MySQL 3306 only from Private App subnets"
  vpc_id      = local.vpc_id

  ingress {
    description = "MySQL from EKS Private App subnets"
    from_port   = 3306
    to_port     = 3306
    protocol    = "tcp"
    cidr_blocks = local.private_app_subnet_cidrs
  }

  tags = {
    Name = "${local.name_prefix}-catalog-mysql-sg"
  }
}

resource "aws_security_group" "postgres" {
  name        = "${local.name_prefix}-orders-pg-sg"
  description = "Allow PostgreSQL 5432 only from Private App subnets"
  vpc_id      = local.vpc_id

  ingress {
    description = "PostgreSQL from EKS Private App subnets"
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    cidr_blocks = local.private_app_subnet_cidrs
  }

  tags = {
    Name = "${local.name_prefix}-orders-pg-sg"
  }
}

resource "aws_security_group" "valkey" {
  name        = "${local.name_prefix}-checkout-valkey-sg"
  description = "Allow Valkey/Redis 6379 only from Private App subnets"
  vpc_id      = local.vpc_id

  ingress {
    description = "Valkey TLS from EKS Private App subnets"
    from_port   = 6379
    to_port     = 6379
    protocol    = "tcp"
    cidr_blocks = local.private_app_subnet_cidrs
  }

  tags = {
    Name = "${local.name_prefix}-checkout-valkey-sg"
  }
}

# --- Random Passwords ---
resource "random_password" "catalog_db" {
  length  = 24
  special = false
}

resource "random_password" "orders_db" {
  length           = 24
  special          = true
  override_special = "!#$%&*()-_=+[]{}<>:?"
}

resource "random_password" "valkey_auth" {
  length  = 32
  special = false
}

resource "random_password" "grafana_db" {
  length  = 24
  special = false
}

# --- 1. Catalog: Amazon RDS for MySQL ---
resource "aws_db_instance" "catalog" {
  identifier     = "${local.name_prefix}-catalog-mysql"
  engine         = "mysql"
  engine_version = "8.0"
  instance_class = var.rds_instance_class

  allocated_storage     = var.rds_allocated_storage
  max_allocated_storage = var.rds_allocated_storage * 2
  storage_type          = "gp3"
  storage_encrypted     = true
  kms_key_id            = local.data_kms_key_arn

  db_name  = "catalog"
  username = "catalog_admin"
  password = random_password.catalog_db.result

  multi_az               = var.rds_multi_az
  db_subnet_group_name   = aws_db_subnet_group.data.name
  vpc_security_group_ids = [aws_security_group.mysql.id]
  publicly_accessible    = false
  apply_immediately      = true

  backup_retention_period   = 7
  deletion_protection       = var.environment == "prod" ? true : false
  skip_final_snapshot       = var.environment == "dev" ? true : false
  final_snapshot_identifier = var.environment == "prod" ? "${local.name_prefix}-catalog-final" : null

  tags = {
    Name    = "${local.name_prefix}-catalog-mysql"
    Service = "catalog"
  }
}

# --- 2. Orders DB: Amazon RDS for PostgreSQL ---
resource "aws_db_instance" "orders" {
  identifier     = "${local.name_prefix}-orders-pg"
  engine         = "postgres"
  engine_version = "16"
  instance_class = var.rds_instance_class

  allocated_storage     = var.rds_allocated_storage
  max_allocated_storage = var.rds_allocated_storage * 2
  storage_type          = "gp3"
  storage_encrypted     = true
  kms_key_id            = local.data_kms_key_arn

  db_name  = "orders"
  username = "orders_admin"
  password = random_password.orders_db.result

  multi_az               = var.rds_multi_az
  db_subnet_group_name   = aws_db_subnet_group.data.name
  vpc_security_group_ids = [aws_security_group.postgres.id]
  publicly_accessible    = false
  apply_immediately      = true

  backup_retention_period   = 7
  deletion_protection       = var.environment == "prod" ? true : false
  skip_final_snapshot       = var.environment == "dev" ? true : false
  final_snapshot_identifier = var.environment == "prod" ? "${local.name_prefix}-orders-final" : null

  tags = {
    Name    = "${local.name_prefix}-orders-pg"
    Service = "orders"
  }
}

# --- 3. Orders Messaging: Amazon SQS + DLQ ---
resource "aws_sqs_queue" "orders_dlq" {
  name                      = "${local.name_prefix}-orders-dlq"
  message_retention_seconds = 1209600 # 14 days
  kms_master_key_id         = local.data_kms_key_arn

  tags = {
    Name    = "${local.name_prefix}-orders-dlq"
    Service = "orders"
  }
}

resource "aws_sqs_queue" "orders" {
  name                       = "${local.name_prefix}-orders-queue"
  visibility_timeout_seconds = 30
  message_retention_seconds  = 345600 # 4 days
  kms_master_key_id          = local.data_kms_key_arn

  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.orders_dlq.arn
    maxReceiveCount     = 3
  })

  tags = {
    Name    = "${local.name_prefix}-orders-queue"
    Service = "orders"
  }
}

# --- 4. Checkout: Amazon ElastiCache for Valkey ---
resource "aws_elasticache_replication_group" "checkout" {
  replication_group_id = "${local.name_prefix}-checkout-valkey"
  description          = "ElastiCache for Valkey replication group for checkout service"

  engine             = "valkey"
  engine_version     = "7.2"
  node_type          = var.valkey_node_type
  port               = 6379
  num_cache_clusters = var.valkey_num_cache_clusters
  subnet_group_name  = aws_elasticache_subnet_group.valkey.name
  security_group_ids = [aws_security_group.valkey.id]

  multi_az_enabled           = var.valkey_multi_az_enabled
  automatic_failover_enabled = var.valkey_automatic_failover_enabled

  at_rest_encryption_enabled = true
  kms_key_id                 = local.data_kms_key_arn
  transit_encryption_enabled = true
  auth_token                 = random_password.valkey_auth.result

  tags = {
    Name    = "${local.name_prefix}-checkout-valkey"
    Service = "checkout"
  }
}

# --- 5. Carts: Amazon DynamoDB ---
resource "aws_dynamodb_table" "carts" {
  name         = "${local.name_prefix}-carts"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id"

  attribute {
    name = "id"
    type = "S"
  }

  attribute {
    name = "customerId"
    type = "S"
  }

  global_secondary_index {
    name            = "idx_global_customerId"
    hash_key        = "customerId"
    projection_type = "ALL"
  }

  point_in_time_recovery {
    enabled = true
  }

  server_side_encryption {
    enabled     = true
    kms_key_arn = local.data_kms_key_arn
  }

  tags = {
    Name    = "${local.name_prefix}-carts"
    Service = "carts"
  }
}

# --- 6. AWS Secrets Manager (Credentials & Endpoints) ---
resource "aws_secretsmanager_secret" "catalog_db" {
  name                    = "${local.name_prefix}/catalog/db"
  kms_key_id              = local.data_kms_key_arn
  recovery_window_in_days = var.environment == "dev" ? 0 : 7
}

resource "aws_secretsmanager_secret_version" "catalog_db" {
  secret_id = aws_secretsmanager_secret.catalog_db.id
  secret_string = jsonencode({
    username = aws_db_instance.catalog.username
    password = random_password.catalog_db.result
    host     = aws_db_instance.catalog.address
    port     = aws_db_instance.catalog.port
    dbname   = aws_db_instance.catalog.db_name
    endpoint = "${aws_db_instance.catalog.address}:${aws_db_instance.catalog.port}"
  })
}

resource "aws_secretsmanager_secret" "orders_db" {
  name                    = "${local.name_prefix}/orders/db"
  kms_key_id              = local.data_kms_key_arn
  recovery_window_in_days = var.environment == "dev" ? 0 : 7
}

resource "aws_secretsmanager_secret_version" "orders_db" {
  secret_id = aws_secretsmanager_secret.orders_db.id
  secret_string = jsonencode({
    username = aws_db_instance.orders.username
    password = random_password.orders_db.result
    host     = aws_db_instance.orders.address
    port     = aws_db_instance.orders.port
    dbname   = aws_db_instance.orders.db_name
    endpoint = "${aws_db_instance.orders.address}:${aws_db_instance.orders.port}"
  })
}

resource "aws_secretsmanager_secret" "checkout_valkey" {
  name                    = "${local.name_prefix}/checkout/valkey"
  kms_key_id              = local.data_kms_key_arn
  recovery_window_in_days = var.environment == "dev" ? 0 : 7
}

resource "aws_secretsmanager_secret_version" "checkout_valkey" {
  secret_id = aws_secretsmanager_secret.checkout_valkey.id
  secret_string = jsonencode({
    auth_token = random_password.valkey_auth.result
    host       = aws_elasticache_replication_group.checkout.primary_endpoint_address
    port       = 6379
  })
}

resource "aws_secretsmanager_secret" "grafana_db" {
  name                    = "${local.name_prefix}/grafana/db"
  kms_key_id              = local.data_kms_key_arn
  recovery_window_in_days = var.environment == "dev" ? 0 : 7
}

resource "aws_secretsmanager_secret_version" "grafana_db" {
  secret_id = aws_secretsmanager_secret.grafana_db.id
  secret_string = jsonencode({
    username = "grafana"
    password = random_password.grafana_db.result
    host     = aws_db_instance.orders.address
    port     = aws_db_instance.orders.port
    dbname   = "grafana"
    endpoint = "${aws_db_instance.orders.address}:${aws_db_instance.orders.port}"
  })
}
