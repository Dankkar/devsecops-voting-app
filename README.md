# Example Voting App DevSecOps

This project is a distributed voting application extended with a DevSecOps pipeline for GitHub Actions, AWS EKS, ECR, Helm, and ArgoCD.

The app has five runtime components:

- `vote`: Python Flask web app for voting.
- `redis`: queue for submitted votes.
- `worker`: .NET worker that consumes votes and writes to Postgres.
- `db`: Postgres database.
- `result`: Node.js web app that displays live results.

![Architecture diagram](architecture.excalidraw.png)

## Repository Layout

```text
vote/                         Python voting frontend
result/                       Node.js results frontend
worker/                       .NET vote processor
k8s/helm/voting-app/          Helm chart used by ArgoCD
k8s/argocd/applications/      ArgoCD Application manifests
infra/terraform/              Reusable Terraform modules and AWS roots
.github/workflows/            CI/CD pipelines
.github/actions/              Shared workflow action for failure issues
.pre-commit-config.yaml       Local pre-commit security and quality checks
```

Important distinction:

- `infra/terraform/environments/shared` is the Terraform root environment for the shared AWS platform.
- `k8s/helm/voting-app/values-staging.yaml` and `values-prod.yaml` are application deployment environments used by ArgoCD.

## What You Need

For local development:

- Docker Desktop or Docker Engine with Docker Compose.
- Git.

For Kubernetes and GitOps:

- `kubectl`
- `helm`
- `argocd` CLI
- An EKS cluster created by Terraform or another Kubernetes cluster.

For AWS infrastructure:

- Terraform `>= 1.6`
- AWS CLI credentials with permission to create VPC, EKS, ECR, IAM, and related resources.
- A GitHub repository with Actions enabled.

For local security checks:

- `pre-commit`
- `gitleaks`
- `hadolint`
- `trivy`
- `checkov` if you want an extra IaC scan locally.

## Run Locally With Docker Compose

From the repository root:

```shell
docker compose up --build
```

Open:

- Vote app: <http://localhost:8080>
- Result app: <http://localhost:8081>

Stop and clean up:

```shell
docker compose down
```

To include the seed data job:

```shell
docker compose --profile seed up --build
```

## Run With Legacy Kubernetes Manifests

The original Kubernetes YAML files are still available in `k8s-specifications/`.

Apply:

```shell
kubectl create -f k8s-specifications/
```

Access through NodePort:

- Vote app: node port `31000`
- Result app: node port `31001`

Remove:

```shell
kubectl delete -f k8s-specifications/
```

For the DevSecOps flow, prefer the Helm chart under `k8s/helm/voting-app`.

## Run With Helm

Create a namespace and the database password Secret first. Do not commit real passwords.

```shell
kubectl create namespace voting-staging
kubectl create secret generic voting-app-db \
  -n voting-staging \
  --from-literal=password='<staging-password>'
```

Deploy with Helm:

```shell
helm upgrade --install voting-app k8s/helm/voting-app \
  -n voting-staging \
  -f k8s/helm/voting-app/values-staging.yaml
```

Check rollout:

```shell
kubectl rollout status deployment/vote -n voting-staging
kubectl rollout status deployment/result -n voting-staging
kubectl rollout status deployment/worker -n voting-staging
kubectl get pods -n voting-staging
```

Note: `values-staging.yaml` initially contains placeholder ECR values. In the full pipeline, GitHub Actions replaces those values with signed image digests after images are pushed to ECR.

In staging and prod values, `vote` and `result` are exposed with Kubernetes `LoadBalancer` Services on EKS. After deployment, get their public hostnames:

```shell
kubectl get svc vote -n voting-staging
kubectl get svc result -n voting-staging
```

Use the `vote` external hostname as `STAGING_URL` for OWASP ZAP, for example:

```text
STAGING_URL=http://<vote-load-balancer-hostname>
```

The `worker` component is not exposed through a LoadBalancer because it is a background consumer and has no HTTP port.

Rollback Helm manually:

```shell
helm history voting-app -n voting-staging
helm rollback voting-app <revision> -n voting-staging
```

## Provision AWS Infrastructure

Terraform is written as reusable modules:

- `modules/network`: VPC, subnets, routing, optional NAT gateway.
- `modules/eks`: EKS cluster, managed node group, IAM roles, cluster OIDC provider.
- `modules/ecr`: immutable ECR repositories with scan-on-push and lifecycle policy.
- `modules/github_oidc`: GitHub Actions OIDC role.
- `modules/argocd_bootstrap`: optional ArgoCD install through Helm.

Prepare shared platform variables:

```shell
cp infra/terraform/environments/shared/terraform.tfvars.example \
  infra/terraform/environments/shared/terraform.tfvars
```

Edit:

```text
infra/terraform/environments/shared/terraform.tfvars
```

Set at least:

```text
aws_region
github_owner
github_repository
public_access_cidrs
```

First apply can keep `enable_argocd = false`. This avoids Helm provider issues before the EKS API is reachable.

```shell
terraform -chdir=infra/terraform/environments/shared init
terraform -chdir=infra/terraform/environments/shared plan
terraform -chdir=infra/terraform/environments/shared apply
```

After EKS is reachable, enable ArgoCD if you want Terraform to install it:

```text
enable_argocd = true
```

Then apply again:

```shell
terraform -chdir=infra/terraform/environments/shared apply
```

This creates one shared EKS cluster. Staging and production are separated by Kubernetes namespace and ArgoCD Application, not by separate Terraform roots.

Get outputs:

```shell
terraform -chdir=infra/terraform/environments/shared output
```

Production risk: EKS, NAT gateways, and load balancers can create AWS cost. Run `terraform plan` carefully before applying production changes.

## Configure ArgoCD

Replace the placeholder owner in:

```text
k8s/argocd/applications/staging.yaml
k8s/argocd/applications/prod.yaml
```

Change:

```text
https://github.com/REPLACE_WITH_OWNER/example-voting-app.git
```

to your real repository URL.

Create application namespaces and database Secrets:

```shell
kubectl create namespace voting-staging
kubectl create secret generic voting-app-db \
  -n voting-staging \
  --from-literal=password='<staging-password>'

kubectl create namespace voting-prod
kubectl create secret generic voting-app-db \
  -n voting-prod \
  --from-literal=password='<prod-password>'
```

Apply ArgoCD Applications:

```shell
kubectl apply -f k8s/argocd/applications/staging.yaml
kubectl apply -f k8s/argocd/applications/prod.yaml
```

If Terraform has `argocd_manage_applications = true`, skip the `kubectl apply` commands above. Terraform will create the `voting-staging` and `voting-prod` ArgoCD Applications through the `argocd-apps` Helm release. This is preferred because `terraform destroy` can then delete those Applications first, letting ArgoCD prune app workloads and LoadBalancers before the EKS cluster is removed.

If you already applied the Application YAML manually and want Terraform to manage it instead, delete the manual Applications first:

```shell
kubectl delete application voting-staging -n argocd
kubectl delete application voting-prod -n argocd
```

Validate:

```shell
argocd app get voting-staging
argocd app wait voting-staging --health --sync
argocd app get voting-prod
argocd app wait voting-prod --health --sync
```

Rollback with ArgoCD:

```shell
argocd app history voting-staging
argocd app rollback voting-staging <revision>

argocd app history voting-prod
argocd app rollback voting-prod <revision>
```

## CI/CD Flow

Branch model:

```text
feature/* -> pull request -> dev -> staging -> pull request -> main -> prod
```

PR into `dev` runs:

- Gitleaks secret scan.
- Semgrep SAST.
- Python, Node.js, and .NET dependency checks.
- Terraform format and validation.
- Helm lint and render.
- Trivy config scan.
- Hadolint Dockerfile checks.

Push to `dev` runs:

- Required scans again.
- Docker build for `vote`, `result`, and `worker`.
- Push to ECR.
- SBOM/provenance through Docker Buildx.
- Cosign keyless image signing.
- Cosign signature verification.
- Trivy image scan.
- Update `k8s/helm/voting-app/values-staging.yaml`.
- ArgoCD staging sync.
- OWASP ZAP baseline against staging.
- Automatic PR from `dev` to `main`.

PR into `main` runs release scans again.

Push to `main` runs:

- Promote the already-tested staging image digests into `values-prod.yaml`.
- ArgoCD prod sync.

Current design intentionally promotes the same image digest that passed staging. The Terraform `prod` ECR module exists for future separation, but the release flow keeps image provenance simple by reusing the staging-tested digest.

## GitHub Configuration

Add repository variables:

```text
AWS_REGION
AWS_ROLE_ARN
STAGING_URL
```

`AWS_ROLE_ARN` should come from:

```shell
terraform -chdir=infra/terraform/environments/shared output github_actions_role_arn
```

`STAGING_URL` should be the public `vote` LoadBalancer hostname:

```shell
kubectl get svc vote -n voting-staging
```

Add repository secrets:

```text
ARGOCD_STAGING_SERVER
ARGOCD_STAGING_AUTH_TOKEN
ARGOCD_PROD_SERVER
ARGOCD_PROD_AUTH_TOKEN
```

Because this project uses one shared EKS cluster and one ArgoCD instance, both secret pairs can point to the same server and token.

Recommended branch protection:

- Protect `dev` and `main`.
- Require pull requests.
- Require GitHub Actions checks to pass.
- Prevent direct pushes to `main`.
- Allow GitHub Actions to create pull requests and issues.

Repository settings needed:

- Actions permissions: allow read/write where required by the workflows.
- Workflow permissions: allow GitHub Actions to create pull requests and issues.
- OIDC: no long-lived AWS access keys are needed.

## Failure Issues

Pipeline failures create or update GitHub Issues through:

```text
.github/actions/create-failure-issue/action.yml
```

Labels include:

- `security:secrets`
- `security:sast`
- `security:dependency`
- `security:iac`
- `security:container`
- `security:dast`
- `cd:staging`
- `cd:prod`
- `release:main-pr`
- `devsecops`

The issue body includes workflow, job, branch/ref, commit SHA, and run URL.

## Pre-Commit

Install:

```shell
pip install pre-commit
pre-commit install
```

Run all hooks:

```shell
pre-commit run --all-files
```

Configured checks include YAML/JSON hygiene, Gitleaks, Terraform format/validate, and Hadolint.

## Validation Commands

Local app checks:

```shell
python -m py_compile vote/app.py
node --check result/server.js
dotnet restore worker/Worker.csproj
dotnet build worker/Worker.csproj --no-restore
```

Terraform:

```shell
terraform -chdir=infra/terraform fmt -recursive -check
terraform -chdir=infra/terraform/environments/shared init -backend=false
terraform -chdir=infra/terraform/environments/shared validate
```

Helm and Kubernetes render:

```shell
helm lint k8s/helm/voting-app
helm template voting-app k8s/helm/voting-app -f k8s/helm/voting-app/values-staging.yaml
helm template voting-app k8s/helm/voting-app -f k8s/helm/voting-app/values-prod.yaml
```

Security scans:

```shell
gitleaks detect --source .
trivy config .
checkov -d infra/terraform
```

Cluster validation:

```shell
kubectl get pods -n voting-staging
kubectl rollout status deployment/vote -n voting-staging
kubectl rollout status deployment/result -n voting-staging
kubectl rollout status deployment/worker -n voting-staging
argocd app get voting-staging
argocd app wait voting-staging --health --sync
```

## Rollback Guidance

Staging app rollback:

```shell
git revert <commit-that-updated-values-staging>
argocd app sync voting-staging
```

or:

```shell
argocd app rollback voting-staging <revision>
```

Prod app rollback:

```shell
git revert <commit-that-updated-values-prod>
argocd app sync voting-prod
```

or:

```shell
argocd app rollback voting-prod <revision>
```

Infrastructure rollback:

```shell
git revert <terraform-change-commit>
terraform -chdir=infra/terraform/environments/shared plan
terraform -chdir=infra/terraform/environments/shared apply
```

Do not use `terraform destroy` as the default rollback for EKS or ECR. Destroying ECR can remove image history, and destroying EKS can take the whole environment offline.

## Known Security Notes

- Real database passwords must be stored in Kubernetes Secrets, not in Git.
- GitHub Actions uses AWS OIDC instead of long-lived AWS keys.
- ECR repositories are immutable and scan images on push.
- Helm deploys by image digest after the CI pipeline updates values.
- The current `worker` project targets `net7.0`, which is out of support.
- `Npgsql 4.1.9` is known to have a high severity advisory. The dependency scan may fail until this package is upgraded.

## Clean Up

Local Docker:

```shell
docker compose down -v
```

Legacy Kubernetes manifests:

```shell
kubectl delete -f k8s-specifications/
```

Helm deployment:

```shell
helm uninstall voting-app -n voting-staging
kubectl delete namespace voting-staging
```

Terraform-managed AWS resources require extra care:

```shell
terraform -chdir=infra/terraform/environments/shared plan -destroy
```

Only run `terraform destroy` when you intentionally want to delete the environment.
