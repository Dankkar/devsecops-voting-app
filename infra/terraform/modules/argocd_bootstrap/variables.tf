variable "project_name" {
  description = "Project name used for resource naming."
  type        = string
}

variable "environment" {
  description = "Environment name such as staging or prod."
  type        = string
}

variable "namespace" {
  description = "Namespace where ArgoCD is installed."
  type        = string
  default     = "argocd"
}

variable "chart_version" {
  description = "ArgoCD Helm chart version."
  type        = string
  default     = "7.8.2"
}

variable "service_type" {
  description = "ArgoCD server service type."
  type        = string
  default     = "ClusterIP"
}

variable "manage_applications" {
  description = "Whether this module should manage ArgoCD Applications for staging and prod."
  type        = bool
  default     = true
}

variable "applications_chart_version" {
  description = "argocd-apps Helm chart version."
  type        = string
  default     = "2.0.5"
}

variable "app_repo_url" {
  description = "Git repository URL containing the Helm chart used by ArgoCD Applications."
  type        = string
  default     = null
}

variable "app_chart_path" {
  description = "Path to the application Helm chart inside app_repo_url."
  type        = string
  default     = "k8s/helm/voting-app"
}

variable "staging_target_revision" {
  description = "Git revision watched by the staging ArgoCD Application."
  type        = string
  default     = "dev"
}

variable "prod_target_revision" {
  description = "Git revision watched by the prod ArgoCD Application."
  type        = string
  default     = "main"
}

variable "staging_namespace" {
  description = "Kubernetes namespace for the staging application."
  type        = string
  default     = "voting-staging"
}

variable "prod_namespace" {
  description = "Kubernetes namespace for the prod application."
  type        = string
  default     = "voting-prod"
}

variable "tags" {
  description = "Common tags passed for interface consistency."
  type        = map(string)
}
