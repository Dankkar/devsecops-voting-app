provider "aws" {
  region = var.aws_region

  default_tags {
    tags = local.common_tags
  }
}

data "aws_eks_cluster_auth" "this" {
  name = module.eks.cluster_name
}

provider "kubernetes" {
  host                   = module.eks.cluster_endpoint
  cluster_ca_certificate = base64decode(module.eks.cluster_certificate_authority_data)
  token                  = data.aws_eks_cluster_auth.this.token
}

provider "helm" {
  kubernetes {
    host                   = module.eks.cluster_endpoint
    cluster_ca_certificate = base64decode(module.eks.cluster_certificate_authority_data)
    token                  = data.aws_eks_cluster_auth.this.token
  }
}

locals {
  argocd_app_repo_url = coalesce(var.argocd_app_repo_url, "https://github.com/${var.github_owner}/${var.github_repository}.git")
  common_tags = merge(var.tags, {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
  })
}

module "network" {
  source = "../../modules/network"

  project_name            = var.project_name
  environment             = var.environment
  aws_region              = var.aws_region
  cidr_block              = var.cidr_block
  availability_zone_count = var.availability_zone_count
  enable_nat_gateway      = var.enable_nat_gateway
  tags                    = local.common_tags
}

module "ecr" {
  source = "../../modules/ecr"

  project_name = var.project_name
  environment  = var.environment
  tags         = local.common_tags
}

module "eks" {
  source = "../../modules/eks"

  project_name            = var.project_name
  environment             = var.environment
  subnet_ids              = module.network.private_subnet_ids
  kubernetes_version      = var.kubernetes_version
  endpoint_public_access  = var.endpoint_public_access
  endpoint_private_access = var.endpoint_private_access
  public_access_cidrs     = var.public_access_cidrs
  node_instance_types     = var.node_instance_types
  node_ami_type           = var.node_ami_type
  node_desired_size       = var.node_desired_size
  node_min_size           = var.node_min_size
  node_max_size           = var.node_max_size
  tags                    = local.common_tags
}

module "github_oidc" {
  source = "../../modules/github_oidc"

  project_name             = var.project_name
  environment              = var.environment
  github_owner             = var.github_owner
  github_repository        = var.github_repository
  allowed_branches         = var.allowed_branches
  github_oidc_provider_arn = var.github_oidc_provider_arn
  ecr_repository_arns      = values(module.ecr.repository_arns)
  eks_cluster_arn          = module.eks.cluster_arn
  tags                     = local.common_tags
}

module "argocd_bootstrap" {
  count  = var.enable_argocd ? 1 : 0
  source = "../../modules/argocd_bootstrap"

  project_name        = var.project_name
  environment         = var.environment
  namespace           = var.argocd_namespace
  chart_version       = var.argocd_chart_version
  service_type        = var.argocd_service_type
  manage_applications = var.argocd_manage_applications
  app_repo_url        = local.argocd_app_repo_url
  app_chart_path      = var.argocd_app_chart_path
  staging_namespace   = var.staging_namespace
  prod_namespace      = var.prod_namespace
  tags                = local.common_tags

  depends_on = [module.eks]
}
