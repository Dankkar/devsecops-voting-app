output "namespace" {
  description = "ArgoCD namespace."
  value       = kubernetes_namespace.argocd.metadata[0].name
}

output "release_name" {
  description = "ArgoCD Helm release name."
  value       = helm_release.argocd.name
}

output "server_service_name" {
  description = "Expected ArgoCD server Kubernetes service name."
  value       = "argocd-server"
}

output "applications_release_name" {
  description = "ArgoCD Applications Helm release name when managed by Terraform."
  value       = try(helm_release.argocd_apps[0].name, null)
}
