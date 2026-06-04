locals {
  common_labels = {
    "app.kubernetes.io/managed-by" = "terraform"
    "app.kubernetes.io/part-of"    = var.project_name
    "app.kubernetes.io/instance"   = var.environment
  }
}

resource "kubernetes_namespace" "argocd" {
  metadata {
    name   = var.namespace
    labels = local.common_labels
  }
}

resource "helm_release" "argocd" {
  name       = "argocd"
  namespace  = kubernetes_namespace.argocd.metadata[0].name
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argo-cd"
  version    = var.chart_version

  values = [
    yamlencode({
      server = {
        service = {
          type = var.service_type
        }
      }
      configs = {
        params = {
          "server.insecure" = false
        }
      }
    })
  ]
}

resource "helm_release" "argocd_apps" {
  count = var.manage_applications && var.app_repo_url != null ? 1 : 0

  name       = "voting-applications"
  namespace  = kubernetes_namespace.argocd.metadata[0].name
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argocd-apps"
  version    = var.applications_chart_version
  timeout    = 600

  values = [
    yamlencode({
      applications = {
        voting-staging = {
          namespace = kubernetes_namespace.argocd.metadata[0].name
          finalizers = [
            "resources-finalizer.argocd.argoproj.io"
          ]
          project = "default"
          source = {
            repoURL        = var.app_repo_url
            targetRevision = var.staging_target_revision
            path           = var.app_chart_path
            helm = {
              valueFiles = [
                "values.yaml",
                "values-staging.yaml"
              ]
            }
          }
          destination = {
            server    = "https://kubernetes.default.svc"
            namespace = var.staging_namespace
          }
          syncPolicy = {
            automated = {
              prune    = true
              selfHeal = true
            }
            syncOptions = [
              "CreateNamespace=true"
            ]
          }
        }
        voting-prod = {
          namespace = kubernetes_namespace.argocd.metadata[0].name
          finalizers = [
            "resources-finalizer.argocd.argoproj.io"
          ]
          project = "default"
          source = {
            repoURL        = var.app_repo_url
            targetRevision = var.prod_target_revision
            path           = var.app_chart_path
            helm = {
              valueFiles = [
                "values.yaml",
                "values-prod.yaml"
              ]
            }
          }
          destination = {
            server    = "https://kubernetes.default.svc"
            namespace = var.prod_namespace
          }
          syncPolicy = {
            automated = {
              prune    = true
              selfHeal = true
            }
            syncOptions = [
              "CreateNamespace=true"
            ]
          }
        }
      }
    })
  ]

  depends_on = [helm_release.argocd]
}
