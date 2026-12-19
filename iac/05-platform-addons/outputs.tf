output "argocd_namespace" {
  description = "Namespace where ArgoCD is installed"
  value       = kubernetes_namespace_v1.argocd.metadata[0].name
}

output "gitops_repo_url" {
  description = "GitOps repository URL configured in ArgoCD Root Application"
  value       = var.gitops_repo_url
}
