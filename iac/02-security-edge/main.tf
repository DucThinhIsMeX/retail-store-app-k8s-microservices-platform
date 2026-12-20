locals {
  name_prefix           = "${var.project_name}-${var.environment}"
  services              = toset(["ui", "catalog", "carts", "orders", "checkout"])
  has_certificate_arn   = trimspace(var.certificate_arn) != ""
  has_domain            = trimspace(var.domain_name) != ""
  should_create_acm     = local.has_domain && !local.has_certificate_arn
  has_route53_zone_name = trimspace(var.route53_zone_name) != ""
  derived_r53_zone_name = local.has_route53_zone_name ? trimspace(var.route53_zone_name) : (local.has_domain ? replace(trimspace(var.domain_name), "/^[^.]+\\./", "") : "")
  create_r53_zone       = var.create_route53_zone && local.derived_r53_zone_name != ""
  lookup_r53_zone       = local.should_create_acm && !var.create_route53_zone && local.has_route53_zone_name
  auto_validate_r53_acm = local.should_create_acm && (local.create_r53_zone || local.lookup_r53_zone)
  effective_r53_zone_id = local.create_r53_zone ? aws_route53_zone.main[0].zone_id : (local.lookup_r53_zone ? data.aws_route53_zone.selected[0].zone_id : "")
}

data "aws_caller_identity" "current" {}

# --- KMS Keys (Envelope Encryption) ---
resource "aws_kms_key" "eks" {
  description             = "KMS key for EKS Kubernetes Secrets envelope encryption"
  deletion_window_in_days = 14
  enable_key_rotation     = true

  tags = {
    Name = "${local.name_prefix}-eks-kms"
  }
}

resource "aws_kms_alias" "eks" {
  name          = "alias/${local.name_prefix}-eks"
  target_key_id = aws_kms_key.eks.key_id
}

resource "aws_kms_key" "data" {
  description             = "KMS key for RDS, ElastiCache Valkey, DynamoDB, SQS, and S3 encryption"
  deletion_window_in_days = 14
  enable_key_rotation     = true

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "EnableRootAccountPermissions"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
        }
        Action   = "kms:*"
        Resource = "*"
      },
      {
        Sid    = "AllowSQSAndRDSAndS3Services"
        Effect = "Allow"
        Principal = {
          Service = [
            "sqs.amazonaws.com",
            "rds.amazonaws.com",
            "elasticache.amazonaws.com",
            "s3.amazonaws.com",
            "secretsmanager.amazonaws.com"
          ]
        }
        Action = [
          "kms:Encrypt",
          "kms:Decrypt",
          "kms:ReEncrypt*",
          "kms:GenerateDataKey*",
          "kms:DescribeKey"
        ]
        Resource = "*"
      }
    ]
  })

  tags = {
    Name = "${local.name_prefix}-data-kms"
  }
}

resource "aws_kms_alias" "data" {
  name          = "alias/${local.name_prefix}-data"
  target_key_id = aws_kms_key.data.key_id
}

# --- Private Amazon ECR Repositories (Optional Toggle) ---
resource "aws_ecr_repository" "microservices" {
  for_each             = var.enable_private_ecr ? local.services : toset([])
  name                 = "${local.name_prefix}/${each.key}"
  image_tag_mutability = "IMMUTABLE"
  force_delete         = var.environment == "dev" ? true : false

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "KMS"
    kms_key         = aws_kms_key.data.arn
  }

  tags = {
    Name    = "${local.name_prefix}-ecr-${each.key}"
    Service = each.key
  }
}

resource "aws_ecr_lifecycle_policy" "microservices" {
  for_each   = var.enable_private_ecr ? local.services : toset([])
  repository = aws_ecr_repository.microservices[each.key].name

  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Expire untagged images older than 7 days"
        selection = {
          tagStatus   = "untagged"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = 7
        }
        action = {
          type = "expire"
        }
      },
      {
        rulePriority = 2
        description  = "Keep last 15 tagged images"
        selection = {
          tagStatus     = "tagged"
          tagPrefixList = ["v", "1."]
          countType     = "imageCountMoreThan"
          countNumber   = 15
        }
        action = {
          type = "expire"
        }
      }
    ]
  })
}

# --- AWS WAF v2 (Regional for ALB) ---
resource "aws_wafv2_web_acl" "alb" {
  count       = var.enable_waf ? 1 : 0
  name        = "${local.name_prefix}-alb-waf"
  description = "WAFv2 WebACL for retail-store ALB"
  scope       = "REGIONAL"

  default_action {
    allow {}
  }

  rule {
    name     = "AWSManagedRulesCommonRuleSet"
    priority = 10

    override_action {
      none {}
    }

    statement {
      managed_rule_group_statement {
        name        = "AWSManagedRulesCommonRuleSet"
        vendor_name = "AWS"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "${local.name_prefix}-waf-common"
      sampled_requests_enabled   = true
    }
  }

  rule {
    name     = "AWSManagedRulesKnownBadInputsRuleSet"
    priority = 20

    override_action {
      none {}
    }

    statement {
      managed_rule_group_statement {
        name        = "AWSManagedRulesKnownBadInputsRuleSet"
        vendor_name = "AWS"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "${local.name_prefix}-waf-bad-inputs"
      sampled_requests_enabled   = true
    }
  }

  rule {
    name     = "AWSManagedRulesSQLiRuleSet"
    priority = 25

    override_action {
      none {}
    }

    statement {
      managed_rule_group_statement {
        name        = "AWSManagedRulesSQLiRuleSet"
        vendor_name = "AWS"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "${local.name_prefix}-waf-sqli"
      sampled_requests_enabled   = true
    }
  }

  rule {
    name     = "RateLimitPerIP"
    priority = 30

    action {
      block {}
    }

    statement {
      rate_based_statement {
        limit              = var.waf_rate_limit
        aggregate_key_type = "IP"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "${local.name_prefix}-waf-rate-limit"
      sampled_requests_enabled   = true
    }
  }

  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = "${local.name_prefix}-alb-waf"
    sampled_requests_enabled   = true
  }

  tags = {
    Name = "${local.name_prefix}-alb-waf"
  }
}

# --- Optional ACM Certificate (External DNS CNAME or Optional Route 53 Auto-Validation) ---
resource "aws_route53_zone" "main" {
  count = local.create_r53_zone ? 1 : 0
  name  = local.derived_r53_zone_name

  tags = {
    Name = "${local.name_prefix}-r53-zone"
  }
}

data "aws_route53_zone" "selected" {
  count        = local.lookup_r53_zone ? 1 : 0
  name         = var.route53_zone_name
  private_zone = false
}

resource "aws_acm_certificate" "alb" {
  count             = local.should_create_acm ? 1 : 0
  domain_name       = var.domain_name
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Name = "${local.name_prefix}-acm-cert"
  }
}

resource "aws_route53_record" "acm_validation" {
  for_each = local.auto_validate_r53_acm ? {
    for dvo in aws_acm_certificate.alb[0].domain_validation_options : dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }
  } : {}

  allow_overwrite = true
  name            = each.value.name
  records         = [each.value.record]
  ttl             = 60
  type            = each.value.type
  zone_id         = local.effective_r53_zone_id
}

resource "aws_acm_certificate_validation" "alb" {
  count                   = local.auto_validate_r53_acm ? 1 : 0
  certificate_arn         = aws_acm_certificate.alb[0].arn
  validation_record_fqdns = [for record in aws_route53_record.acm_validation : record.fqdn]
}
