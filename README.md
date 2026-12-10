# UnitSync AWS Infrastructure

OpenTofu and Terragrunt infrastructure for UnitSync on AWS.

## Project retired — teardown on 23 October 2026

The project was scrapped and its paid application infrastructure was removed at the owner's request. This repository preserves the original infrastructure definitions and historical deployment instructions; they do not describe the current deployed state. Do not bootstrap, apply, or resume deployment without a new explicit request.

### Removed

- Staging ECS backend, all three S3/CloudFront frontends, ALB, and their application DNS aliases.
- RDS PostgreSQL, automated database snapshots/backups, and ElastiCache. No final database snapshot was retained.
- Application and shared artifact buckets, including stored object versions and delete markers; all shared ECR images.
- Application log groups and monitoring alarms, plus supporting resources in the destroyed stacks.
- Shared and staging remote-state buckets, including their object history. The backend paths configured in this repository no longer exist.

OpenTofu successfully destroyed 81 managed resources across 11 stacks. State-bucket removal and KMS scheduling were completed separately through AWS APIs.

### Retained by request

- The **paid** Route 53 hosted zone for `unitsync.one`, to preserve website and email DNS. All 11 main website/email records were verified unchanged.
- The `docs.stg.unitsync.one` record pointing to the existing Cloudflare Pages site.
- Free account/access foundations, staging VPC/subnets/security groups, ACM certificates, messaging queues, and the separate GitHub OIDC roles.
- Empty shared ECR repositories and free billing dashboards/budgets. AWS accounts remain open.

The retained DNS zone continues to incur charges. This teardown does not cancel charges already incurred.

### Scheduled deletions

- The backend runtime, database URL, and cache authentication secrets were marked for deletion with the configured seven-day recovery window. They were absent from the final active-secret inventory.
- The shared state-encryption KMS key was verified in `PendingDeletion`, scheduled for **30 October 2026 at 22:31 Asia/Dubai**. This is a scheduled deletion, not confirmation that the key has already been permanently deleted.

### Verification and local state

The final 21 live checks found no remaining staging application services, database/cache backups, active secrets, logs, alarms, public IP allocations, EBS volumes, NAT gateways, VPC endpoints, S3 buckets, or shared container images. Bucket checks covered all four accounts. Separate checks found no compute, database, cache, disk, public IP, or NAT resources in shared, production, or management. Tagged-resource discovery covered 17 enabled regions per shared/staging/production account and found only Mumbai resources and the expected global services. These are observations from the teardown date, not ongoing monitoring.

Private state snapshots are stored on the teardown machine in `local-teardown-state-20261023/`, outside Git tracking through the existing state-file ignore rules. `latest-shared/` contains four snapshots and `latest-staging/` contains 16; `state-shared/` and `state-staging/` contain earlier snapshots. They are infrastructure state snapshots, not database or application-data backups. State can contain secrets; do not commit or publish these files.

The snapshots do not configure a working local backend automatically, and bootstrap snapshots still record resources subsequently deleted through AWS APIs. Any future infrastructure work must reconcile the retained resources and state before planning or applying; an empty state could attempt to recreate existing resources.

## Historical architecture and deployment reference

The remaining sections describe the pre-teardown design and workflows.

Public portfolio example. The account inventory and setup tracker use fictional identities.
For a deployment, set `UNITSYNC_STAGING_ACCOUNT_ID`, `UNITSYNC_PRODUCTION_ACCOUNT_ID`,
`UNITSYNC_SHARED_ACCOUNT_ID`, `UNITSYNC_MANAGEMENT_ACCOUNT_ID` and
`UNITSYNC_ROUTE53_ZONE_ID` from your private inventory. The staging OIDC smoke workflow
reads `UNITSYNC_STAGING_ACCOUNT_ID` from GitHub environment variables. For bootstrap,
copy the example tfvars to a private file and fill in the intended reader accounts.

Original intent:

- Build both `staging` and `production` infrastructure code from day one.
- Apply `staging` first.
- Keep `production` fully scaffolded, but do not apply it until explicitly approved.
- Use granular Terragrunt state files per environment stack.
- Keep the container registry in shared infrastructure, not in staging or production.
- Keep atomic modules in `modules/` and composed wrapper modules in `wrappers/`.
- Use environment slugs `stg` and `prod`.
- Use the resource naming pattern `us-<env>-<region>-<resource>-<purpose>-<scope>-<nn>`.

## Design Docs

- [AWS infra plan](docs/design/aws-infra-plan.md)
- [Naming conventions](docs/design/naming-conventions.md)
- [AWS account foundation](docs/design/aws-account-foundation.md)
- [AWS component inventory](docs/design/aws-component-inventory.md)
- [AWS cost plan](docs/design/aws-cost-plan.md)
- [AWS architecture implementation guide](docs/guides/aws-architecture-implementation-guide.md)
- [Docs site AWS implementation guide](docs/guides/docs-site-aws-implementation-guide.md)

## Toolchain

The original toolchain baseline was:

- OpenTofu `1.12.1`
- Terragrunt `1.0.7`
- AWS CLI `2.35.1`
- pre-commit `4.5.1`
- TFLint `0.63.1`
- Trivy `0.71.0`
- terraform-docs `0.24.0`

The same versions are recorded in `.tool-versions`.

## Layout

```text
bootstrap/              # one-time state bucket per account
modules/                # small reusable modules owned by this repo
wrappers/               # composed stack modules used by environments
envs/staging/           # first apply target
envs/production/        # code complete, apply later
envs/shared/            # cross-environment resources such as ECR
root.hcl                # shared Terragrunt backend/provider/version generation
```

Environment stack order:

```text
shared/registry -> shared/artifacts -> network -> certificates -> postgres -> cache -> storage -> messaging -> app-config -> ingress -> backend-service -> frontend-cac -> frontend-platform -> frontend-docs -> observability
```

The historical backend layout used a separate state object per stack. The shared and staging buckets below were deleted; production was scaffolded but not deployed:

```text
s3://us-tfstate-shared-ap-south-1-reg-01/shared/registry/tofu.tfstate
s3://us-tfstate-shared-ap-south-1-reg-01/shared/artifacts/tofu.tfstate

s3://us-tfstate-stg-ap-south-1-reg-01/staging/network/tofu.tfstate
s3://us-tfstate-stg-ap-south-1-reg-01/staging/certificates/tofu.tfstate
s3://us-tfstate-stg-ap-south-1-reg-01/staging/postgres/tofu.tfstate
s3://us-tfstate-stg-ap-south-1-reg-01/staging/cache/tofu.tfstate
s3://us-tfstate-stg-ap-south-1-reg-01/staging/storage/tofu.tfstate
s3://us-tfstate-stg-ap-south-1-reg-01/staging/messaging/tofu.tfstate
s3://us-tfstate-stg-ap-south-1-reg-01/staging/app-config/tofu.tfstate
s3://us-tfstate-stg-ap-south-1-reg-01/staging/ingress/tofu.tfstate
s3://us-tfstate-stg-ap-south-1-reg-01/staging/backend-service/tofu.tfstate
s3://us-tfstate-stg-ap-south-1-reg-01/staging/frontend-cac/tofu.tfstate
s3://us-tfstate-stg-ap-south-1-reg-01/staging/frontend-platform/tofu.tfstate
s3://us-tfstate-stg-ap-south-1-reg-01/staging/frontend-docs/tofu.tfstate
s3://us-tfstate-stg-ap-south-1-reg-01/staging/observability/tofu.tfstate

s3://us-tfstate-prod-ap-south-1-reg-01/production/network/tofu.tfstate
s3://us-tfstate-prod-ap-south-1-reg-01/production/certificates/tofu.tfstate
s3://us-tfstate-prod-ap-south-1-reg-01/production/postgres/tofu.tfstate
s3://us-tfstate-prod-ap-south-1-reg-01/production/cache/tofu.tfstate
s3://us-tfstate-prod-ap-south-1-reg-01/production/storage/tofu.tfstate
s3://us-tfstate-prod-ap-south-1-reg-01/production/messaging/tofu.tfstate
s3://us-tfstate-prod-ap-south-1-reg-01/production/app-config/tofu.tfstate
s3://us-tfstate-prod-ap-south-1-reg-01/production/ingress/tofu.tfstate
s3://us-tfstate-prod-ap-south-1-reg-01/production/backend-service/tofu.tfstate
s3://us-tfstate-prod-ap-south-1-reg-01/production/frontend-cac/tofu.tfstate
s3://us-tfstate-prod-ap-south-1-reg-01/production/frontend-platform/tofu.tfstate
s3://us-tfstate-prod-ap-south-1-reg-01/production/frontend-docs/tofu.tfstate
s3://us-tfstate-prod-ap-south-1-reg-01/production/observability/tofu.tfstate
```

## Local Development

Staging defaults to local wrapper/module sources so the module code can be built before the first release tag:

```bash
cd envs/staging/network
terragrunt plan
```

Production defaults to git-tagged module sources. To inspect production against local modules without applying:

```bash
export INFRA_LOCAL_MODULES=true
cd envs/production/network
terragrunt plan
```

Do not apply production until the release tag and AWS cutover plan are approved.

## Bootstrap

Bootstrap is separate because the state bucket must exist before normal Terragrunt stacks can use it.

```bash
cd bootstrap
tofu init
tofu plan -var-file=staging.tfvars.example
tofu apply -var-file=staging.tfvars.example
```

Run the same bootstrap flow with `production.tfvars.example` in the production account before production planning. The Terragrunt backend uses OpenTofu S3-native lockfiles, so use OpenTofu `>= 1.10`; do not operate this state with Terraform CLI.

Copy `bootstrap/shared.tfvars.example` to `bootstrap/shared.tfvars`, fill in the reader account IDs, and run bootstrap in the shared account before applying `envs/shared/registry`, because staging and production backend services consume the shared ECR repository URL.

## Pre-Commit

Install hooks:

```bash
pre-commit install
```

Run all hooks:

```bash
pre-commit run --all-files
```

Hooks cover OpenTofu formatting, Terragrunt HCL formatting/validation, TFLint, Trivy IaC scanning, env stack README generation, and `terraform-docs` for `modules/`.

### Stack documentation

Env stack READMEs under `envs/staging/*/README.md` are generated from Terragrunt dependencies and `wrappers/*/outputs.tf`. Curated summaries and notes live in `scripts/env-stack-metadata.json`.

```bash
# Regenerate staging stack READMEs
python3 scripts/generate-env-stack-readmes.py --env staging

# Verify docs are current (CI-friendly)
python3 scripts/generate-env-stack-readmes.py --env staging --check

# Regenerate atomic module READMEs (terraform-docs)
./scripts/terraform-docs-modules.sh
```

Edit hand-written stack context in `scripts/env-stack-metadata.json`. Do not edit generated sections between `<!-- BEGIN_STACK_DOCS -->` markers.
