output "eks_cluster_name" {
  description = "EKS cluster name."
  value       = module.eks.cluster_name
}

output "eks_cluster_endpoint" {
  description = "EKS cluster endpoint."
  value       = module.eks.cluster_endpoint
}

output "ecr_repository_urls" {
  description = "ECR repository URLs keyed by service name."
  value       = module.ecr.repository_urls
}

output "github_actions_role_arn" {
  description = "IAM role ARN for GitHub Actions OIDC."
  value       = module.github_oidc.role_arn
}

output "argocd_namespace" {
  description = "ArgoCD namespace when bootstrap is enabled."
  value       = try(module.argocd_bootstrap[0].namespace, null)
}

output "argocd_server_service_name" {
  description = "ArgoCD server service name when bootstrap is enabled."
  value       = try(module.argocd_bootstrap[0].server_service_name, null)
}

output "argocd_applications_release_name" {
  description = "ArgoCD Applications Helm release name when managed by Terraform."
  value       = try(module.argocd_bootstrap[0].applications_release_name, null)
}
