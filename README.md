# UnitSync AWS Infrastructure

OpenTofu and Terragrunt infrastructure for UnitSync on AWS.

Current intent:

- Build both `staging` and `production` infrastructure code from day one.
- Apply `staging` first.
- Keep `production` fully scaffolded, but do not apply it until explicitly approved.
- Use granular Terragrunt state files per environment stack.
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

The local machine currently has:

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
bootstrap/              # one-time state bucket and GitHub OIDC plan role
modules/                # small reusable modules owned by this repo
wrappers/               # composed stack modules used by environments
envs/staging/           # first apply target
envs/production/        # code complete, apply later
root.hcl                # shared Terragrunt backend/provider/version generation
```

Environment stack order:

```text
network -> certificates -> data -> storage -> compute -> frontends -> observability
```

Each stack gets a separate state object:

```text
s3://us-tfstate-stg-ap-south-1-reg-01/staging/network/tofu.tfstate
s3://us-tfstate-stg-ap-south-1-reg-01/staging/certificates/tofu.tfstate
s3://us-tfstate-stg-ap-south-1-reg-01/staging/data/tofu.tfstate
s3://us-tfstate-stg-ap-south-1-reg-01/staging/storage/tofu.tfstate
s3://us-tfstate-stg-ap-south-1-reg-01/staging/compute/tofu.tfstate
s3://us-tfstate-stg-ap-south-1-reg-01/staging/frontends/tofu.tfstate
s3://us-tfstate-stg-ap-south-1-reg-01/staging/observability/tofu.tfstate

s3://us-tfstate-prod-ap-south-1-reg-01/production/network/tofu.tfstate
s3://us-tfstate-prod-ap-south-1-reg-01/production/certificates/tofu.tfstate
s3://us-tfstate-prod-ap-south-1-reg-01/production/data/tofu.tfstate
s3://us-tfstate-prod-ap-south-1-reg-01/production/storage/tofu.tfstate
s3://us-tfstate-prod-ap-south-1-reg-01/production/compute/tofu.tfstate
s3://us-tfstate-prod-ap-south-1-reg-01/production/frontends/tofu.tfstate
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

## Pre-Commit

Install hooks:

```bash
pre-commit install
```

Run all hooks:

```bash
pre-commit run --all-files
```

Hooks cover OpenTofu formatting, Terragrunt HCL formatting/validation, TFLint, and Trivy IaC scanning.
