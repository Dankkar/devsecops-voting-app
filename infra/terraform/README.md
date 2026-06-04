# Terraform AWS DevSecOps Infrastructure

Reusable Terraform modules for the example voting app DevSecOps platform.

## Layout

- `modules/network`: VPC, subnets, routing, optional NAT gateway.
- `modules/eks`: EKS cluster, managed node group, cluster OIDC provider.
- `modules/ecr`: immutable ECR repositories with scan-on-push and lifecycle policy.
- `modules/github_oidc`: GitHub Actions OIDC role for ECR push and EKS access.
- `modules/argocd_bootstrap`: optional ArgoCD Helm installation.
- `environments/shared`: thin root that creates the shared EKS platform for both app namespaces.

## First Apply Notes

EKS and Helm providers can require a two-step apply when bootstrapping a new cluster.
Use `enable_argocd = false` for the first apply if provider authentication fails, then set it to `true` and apply again. The application environments are Kubernetes namespaces (`voting-staging` and `voting-prod`), not separate Terraform roots.

The Helm app exposes the web-facing `vote` and `result` services as Kubernetes `LoadBalancer` Services in staging/prod values. The `worker` stays internal because it is a background consumer with no HTTP endpoint.

When `enable_argocd = true` and `argocd_manage_applications = true`, Terraform also installs the `argocd-apps` Helm release that creates `voting-staging` and `voting-prod` ArgoCD Applications. Those Applications include the ArgoCD resources finalizer, so `terraform destroy` deletes app workloads and LoadBalancers before removing ArgoCD and EKS.

Do not also run `kubectl apply -f k8s/argocd/applications/*.yaml` unless `argocd_manage_applications = false`; otherwise the same ArgoCD Application resources may be managed by two tools.

## Validation

```shell
terraform -chdir=infra/terraform/environments/shared fmt -recursive -check
terraform -chdir=infra/terraform/environments/shared init
terraform -chdir=infra/terraform/environments/shared validate
terraform -chdir=infra/terraform/environments/shared plan -var-file=terraform.tfvars
checkov -d infra/terraform
trivy config infra/terraform
```

## Rollback

Do not destroy shared EKS or ECR infrastructure as a default rollback. Revert the Terraform change, run `terraform plan`, then apply the reverted configuration. For workload rollback, revert the GitOps values commit or use ArgoCD rollback.
