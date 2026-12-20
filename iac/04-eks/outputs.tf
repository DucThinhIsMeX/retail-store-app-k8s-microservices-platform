output "cluster_name" {
  description = "EKS cluster name"
  value       = aws_eks_cluster.main.name
}

output "cluster_endpoint" {
  description = "EKS cluster API server endpoint"
  value       = aws_eks_cluster.main.endpoint
}

output "cluster_certificate_authority_data" {
  description = "Base64 encoded CA data for EKS cluster"
  value       = aws_eks_cluster.main.certificate_authority[0].data
}

output "karpenter_node_role_name" {
  description = "IAM role name for Karpenter-provisioned EC2 nodes"
  value       = var.use_lab_role ? "LabRole" : aws_iam_role.karpenter_node[0].name
}

output "karpenter_interruption_queue_name" {
  description = "SQS interruption queue name for Karpenter"
  value       = aws_sqs_queue.karpenter_interruption.name
}

output "loki_s3_bucket_name" {
  description = "S3 bucket name for Loki log storage"
  value       = "${local.name_prefix}-loki-logs-${data.aws_caller_identity.current.account_id}"
}
