variable "project_name" {
  description = "Project name used for resource naming."
  type        = string
  default     = "example-voting-app"
}

variable "environment" {
  description = "Shared platform environment name."
  type        = string
  default     = "shared"
}

variable "aws_region" {
  description = "AWS region."
  type        = string
}

variable "cidr_block" {
  description = "VPC CIDR block."
  type        = string
  default     = "10.20.0.0/16"
}

variable "availability_zone_count" {
  description = "Number of availability zones to use."
  type        = number
  default     = 2
}

variable "enable_nat_gateway" {
  description = "Whether private subnets should route outbound traffic through NAT gateways."
  type        = bool
  default     = true
}

variable "github_owner" {
  description = "GitHub organization or user that owns the repository."
  type        = string
}

variable "github_repository" {
  description = "GitHub repository name."
  type        = string
}

variable "allowed_branches" {
  description = "GitHub branches allowed to assume the CI/CD role."
  type        = list(string)
  default     = ["dev", "main"]
}

variable "github_oidc_provider_arn" {
  description = "Existing GitHub Actions OIDC provider ARN. Leave null to let Terraform create one."
  type        = string
  default     = null
}

variable "kubernetes_version" {
  description = "EKS Kubernetes version."
  type        = string
  default     = "1.34"
}

variable "node_ami_type" {
  description = "AMI type for the EKS managed node group."
  type        = string
  default     = "AL2023_x86_64_STANDARD"
}

variable "endpoint_public_access" {
  description = "Whether the EKS API server endpoint is publicly reachable."
  type        = bool
  default     = true
}

variable "endpoint_private_access" {
  description = "Whether the EKS API server endpoint is reachable inside the VPC."
  type        = bool
  default     = true
}

variable "public_access_cidrs" {
  description = "CIDR ranges allowed to reach the public EKS API endpoint."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "node_instance_types" {
  description = "EKS managed node group instance types."
  type        = list(string)
  default     = ["t3.medium"]
}

variable "node_desired_size" {
  description = "Desired number of worker nodes."
  type        = number
  default     = 2
}

variable "node_min_size" {
  description = "Minimum number of worker nodes."
  type        = number
  default     = 1
}

variable "node_max_size" {
  description = "Maximum number of worker nodes."
  type        = number
  default     = 3
}

variable "enable_argocd" {
  description = "Whether to install ArgoCD with Helm."
  type        = bool
  default     = false
}

variable "argocd_namespace" {
  description = "Namespace where ArgoCD is installed."
  type        = string
  default     = "argocd"
}

variable "argocd_chart_version" {
  description = "ArgoCD Helm chart version."
  type        = string
  default     = "7.8.2"
}

variable "argocd_service_type" {
  description = "ArgoCD server service type."
  type        = string
  default     = "ClusterIP"
}

variable "argocd_manage_applications" {
  description = "Whether Terraform should manage ArgoCD Applications for staging and prod."
  type        = bool
  default     = true
}

variable "argocd_app_repo_url" {
  description = "Git repository URL containing the Helm chart used by ArgoCD Applications. Defaults to this GitHub repository."
  type        = string
  default     = null
}

variable "argocd_app_chart_path" {
  description = "Path to the application Helm chart inside argocd_app_repo_url."
  type        = string
  default     = "k8s/helm/voting-app"
}

variable "staging_namespace" {
  description = "Kubernetes namespace for staging application."
  type        = string
  default     = "voting-staging"
}

variable "prod_namespace" {
  description = "Kubernetes namespace for prod application."
  type        = string
  default     = "voting-prod"
}

variable "tags" {
  description = "Additional tags to apply to resources."
  type        = map(string)
  default     = {}
}
