variable "project_name" {
  description = "Project name used for resource naming."
  type        = string
}

variable "environment" {
  description = "Environment name such as staging or prod."
  type        = string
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
  description = "Branches allowed to assume the GitHub Actions role."
  type        = list(string)
  default     = ["dev", "main"]
}

variable "ecr_repository_arns" {
  description = "ECR repository ARNs that GitHub Actions can push to."
  type        = list(string)
}

variable "eks_cluster_arn" {
  description = "EKS cluster ARN that GitHub Actions can describe."
  type        = string
}

variable "github_oidc_thumbprints" {
  description = "Thumbprints for the GitHub Actions OIDC provider."
  type        = list(string)
  default     = ["6938fd4d98bab03faadb97b34396831e3780aea1"]
}

variable "github_oidc_provider_arn" {
  description = "Existing GitHub Actions OIDC provider ARN. Leave null to let this module create one."
  type        = string
  default     = null
}

variable "tags" {
  description = "Common tags to apply to resources."
  type        = map(string)
}
