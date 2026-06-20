# UnitSync AWS Infrastructure Plan

**Date:** 2026-06-20  
**IaC:** OpenTofu + Terragrunt  
**Status:** Day-one scaffold started. Staging is the first apply target. Production is code-complete but apply-deferred.

## Decisions

| Area | Decision |
| --- | --- |
| Environments | `staging` and `production` from day one |
| Production apply | Do not apply until explicitly approved |
| First apply target | `staging` |
| IaC engine | OpenTofu |
| Orchestration | Terragrunt |
| State | S3 backend with S3-native lockfile, one state object per environment stack |
| Region | `ap-south-1` |
| Env slugs | `staging` -> `stg`, `production` -> `prod` |
| Naming | `us-<env>-<region>-<resource>-<purpose>-<scope>-<nn>`; see `docs/design/naming-conventions.md` |
| Account model | AWS Organizations with management, shared, staging, and production accounts |
| Module style | Small repo-owned atomic modules plus wrapper modules |
| Apply model | Local applies by an admin operator; CI validates and scans only |
| Production module source | Git tag by default |
| Staging module source | Local modules by default while bootstrapping |

## Supporting Design Docs

- `docs/design/naming-conventions.md` defines environment slugs, readable AWS resource naming, tags, SSM paths, and DNS names.
- `docs/design/aws-account-foundation.md` defines the AWS Organizations account model, setup checklist, state bootstrap, SSO profile names, and production apply guardrails.
- `docs/design/aws-component-inventory.md` defines the AWS services needed for UnitSync, version policy, and implementation order.
- `docs/design/aws-cost-plan.md` tracks the monthly AWS cost estimate, budgets, and major cost levers.

## Repository Model

```text
bootstrap/              # one-time state bucket and GitHub OIDC plan role
modules/                # atomic modules: network, rds, redis, alb, ecs, ecr, etc.
wrappers/               # composed modules consumed by Terragrunt env stacks
envs/staging/           # first AWS environment to apply
envs/production/        # full production config, not applied yet
root.hcl                # shared Terragrunt backend/provider/version generation
```

The wrapper layer is deliberate. Atomic modules stay focused and reusable, while wrappers group resources that should usually plan and apply together.

## Stack Order

```text
network -> data -> compute -> frontends -> observability
```

| Stack | Wrapper | Atomic modules |
| --- | --- | --- |
| `network` | `wrappers/network` | `modules/network` |
| `data` | `wrappers/data` | `modules/rds`, `modules/redis` |
| `compute` | `wrappers/compute` | `modules/ecr`, `modules/sqs`, `modules/secrets`, `modules/alb`, `modules/ecs-service` |
| `frontends` | `wrappers/frontends` | `modules/cdn-spa` x2, `modules/dns` |
| `observability` | `wrappers/observability` | `modules/observability` |

## State Layout

Terragrunt derives state keys from each environment stack path:

```text
s3://us-tfstate-stg-ap-south-1-reg-01/staging/network/tofu.tfstate
s3://us-tfstate-stg-ap-south-1-reg-01/staging/data/tofu.tfstate
s3://us-tfstate-stg-ap-south-1-reg-01/staging/compute/tofu.tfstate
s3://us-tfstate-stg-ap-south-1-reg-01/staging/frontends/tofu.tfstate
s3://us-tfstate-stg-ap-south-1-reg-01/staging/observability/tofu.tfstate

s3://us-tfstate-prod-ap-south-1-reg-01/production/network/tofu.tfstate
s3://us-tfstate-prod-ap-south-1-reg-01/production/data/tofu.tfstate
s3://us-tfstate-prod-ap-south-1-reg-01/production/compute/tofu.tfstate
s3://us-tfstate-prod-ap-south-1-reg-01/production/frontends/tofu.tfstate
s3://us-tfstate-prod-ap-south-1-reg-01/production/observability/tofu.tfstate
```

The state bucket is created by `bootstrap/` before environment stacks are initialized.

## Environment Defaults

| Env | Folder | Slug | CIDR | Module source default |
| --- | --- | --- | --- | --- |
| Staging | `envs/staging` | `stg` | `10.10.0.0/16` | local wrappers/modules |
| Production | `envs/production` | `prod` | `10.20.0.0/16` | git tag |

Production can be planned against local modules by setting `INFRA_LOCAL_MODULES=true`, but production apply remains blocked by policy until approved.

## Cost Posture

Current low-traffic estimate:

| Scenario | Expected monthly cost |
| --- | ---: |
| Staging only, no NAT Gateway | `$65-$90` |
| Production only, no NAT Gateway | `$80-$130` |
| Staging + production, no NAT Gateway | `$130-$180` |

NAT Gateway is the largest optional cost lever and should not be enabled by default. See `docs/design/aws-cost-plan.md`.

## Account Foundation

Use four AWS accounts under AWS Organizations:

```text
UnitSync Management Account
UnitSync Shared Account
UnitSync Staging Account
UnitSync Production Account
```

Staging and production should not share an AWS account. This prevents accidental cross-environment access and keeps budgets, state, IAM, quotas, and data isolated.

Initial workload bootstrap creates one state backend per workload account:

```text
us-tfstate-stg-ap-south-1-reg-01
us-tfstate-prod-ap-south-1-reg-01
```

Production state and resources are scaffolded in code but not applied until the production checklist is explicitly approved.

## Tooling

Day-one tools:

- OpenTofu
- Terragrunt
- AWS CLI
- pre-commit
- TFLint with AWS ruleset
- Trivy config scan
- terraform-docs

Pre-commit hooks run:

- `tofu fmt -check -recursive`
- `terragrunt hcl format --check`
- `terragrunt hcl validate`
- `tflint --recursive`
- `trivy config`

## Bootstrap Sequence

1. Select the intended AWS account/profile.
2. Run `bootstrap/` from local state.
3. Create the S3 state bucket and CI plan role.
4. Migrate bootstrap state into S3 if desired.
5. Initialize and plan `envs/staging/network`.
6. Build and apply staging stack by stack.
7. Tag a stable module release.
8. Plan production from the tag.
9. Apply production only after explicit approval.

## Resource Roadmap

### Network

- VPC
- public/private subnets
- internet gateway
- route tables
- security groups for ALB, backend, Postgres, and Redis

### Data

- RDS Postgres
- ElastiCache Redis
- private subnet groups
- destructive-change protection on stateful resources
- PostgreSQL target is the latest RDS-supported major in `ap-south-1`, with PostgreSQL 18 preferred if available.
- Cache target is Valkey latest major if compatible, otherwise Redis OSS 7.x.

### Compute

- ECR backend repository
- SQS outbound queue and DLQ
- SSM parameter names for secrets, with values managed manually
- ALB and target group
- ECS Fargate cluster, task definition, service, and IAM roles

### Frontends

- CAC S3 + CloudFront SPA
- Platform Admin S3 + CloudFront SPA
- Route 53 records for managed subdomains
- No ownership of the apex marketing records unless explicitly changed later

### Observability

- CloudWatch log groups
- baseline CloudWatch alarms
- SNS alert topic
- alert delivery Lambda placeholders
- EventBridge schedule for app alert runner
- SSM parameter names for observability credentials

## Current Constraint

The scaffold intentionally defines contracts first. Atomic modules currently contain input/output shells; AWS resource implementation should proceed one stack at a time, starting with `modules/network`.
