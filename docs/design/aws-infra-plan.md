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
| Staging Fargate placement | Public app subnets with public IPs, ALB-only inbound security group, no NAT Gateway |
| Production Fargate placement | Private app subnets, no public IPs, NAT Gateway egress by default |
| DNS ownership | Route 53 hosted zone lives in the shared account; workload stacks output DNS targets |
| Container registry ownership | One shared ECR repository in the shared account for all environments |
| CAC tenancy | CAC is multi-tenant by hostname; tenant communities use wildcard subdomains |
| Docs site | Docusaurus static build deployed to S3 + CloudFront |
| CloudFront TLS | ACM certificates for CloudFront live in `us-east-1` |
| Module style | Small repo-owned atomic modules plus wrapper modules |
| Apply model | Local applies and local validation by an admin operator; hosted automation is intentionally deferred |
| Production module source | Git tag by default |
| Staging module source | Local modules by default while bootstrapping |

## Supporting Design Docs

- `docs/design/naming-conventions.md` defines environment slugs, readable AWS resource naming, tags, Secrets Manager and SSM paths, and DNS names.
- `docs/design/aws-account-foundation.md` defines the AWS Organizations account model, setup checklist, state bootstrap, SSO profile names, and production apply guardrails.
- `docs/design/aws-component-inventory.md` defines the AWS services needed for UnitSync, version policy, and implementation order.
- `docs/design/aws-cost-plan.md` tracks the monthly AWS cost estimate, budgets, and major cost levers.

## Repository Model

```text
bootstrap/              # one-time state bucket per account
modules/                # atomic modules: network, rds, redis, alb, ecs, ecr, etc.
wrappers/               # composed modules consumed by Terragrunt env stacks
envs/staging/           # first AWS environment to apply
envs/production/        # full production config, not applied yet
envs/shared/            # cross-environment shared resources such as ECR
root.hcl                # shared Terragrunt backend/provider/version generation
```

The wrapper layer is deliberate. Atomic modules stay focused and reusable, while wrappers group resources that should usually plan and apply together.

## Stack Order

```text
shared/registry -> shared/artifacts -> network -> certificates -> postgres -> cache -> storage -> messaging -> app-config -> ingress -> backend-service -> frontend-cac -> frontend-platform -> frontend-docs -> observability
```

| Stack | Wrapper | Atomic modules |
| --- | --- | --- |
| `network` | `wrappers/network` | `modules/network` |
| `certificates` | `wrappers/certificates` | `modules/certificates` |
| `postgres` | `wrappers/postgres` | `modules/rds` |
| `cache` | `wrappers/cache` | `modules/redis` |
| `storage` | `wrappers/storage` | `modules/storage` |
| `shared/registry` | `wrappers/registry` | `modules/ecr` |
| `shared/artifacts` | `wrappers/artifacts` | `modules/artifacts` |
| `messaging` | `wrappers/messaging` | `modules/sqs` |
| `app-config` | `wrappers/app-config` | `modules/secrets` |
| `ingress` | `wrappers/ingress` | `modules/alb` |
| `backend-service` | `wrappers/backend-service` | `modules/ecs-service` |
| `frontend-cac` | `wrappers/frontend-cac` | `modules/cdn-spa` |
| `frontend-platform` | `wrappers/frontend-platform` | `modules/cdn-spa` |
| `frontend-docs` | `wrappers/frontend-docs` | `modules/cdn-spa` |
| `observability` | `wrappers/observability` | `modules/observability` |

DNS record creation is intentionally outside the workload frontend stacks because Route 53 is owned by the shared account. A future shared-account DNS stack should consume `certificates`, `ingress`, and frontend outputs and publish validation and application records.

## State Layout

Terragrunt derives state keys from each environment stack path:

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

The state bucket is created by `bootstrap/` before environment stacks are initialized. The backend uses `use_lockfile = true`, which is OpenTofu S3-native locking. This repo requires OpenTofu `>= 1.10` for state locking and should not be operated with Terraform CLI against the same state.

## Environment Defaults

| Env | Folder | Slug | CIDR | Backend subnets | Egress | Module source default |
| --- | --- | --- | --- | --- | --- | --- |
| Shared | `envs/shared` | `shared` | N/A | N/A | N/A | local wrappers/modules |
| Staging | `envs/staging` | `stg` | `10.10.0.0/16` | Public app subnets | Public task IP, no NAT | local wrappers/modules |
| Production | `envs/production` | `prod` | `10.20.0.0/16` | Private app subnets | NAT Gateway by default | git tag |

Production can be planned against local modules by setting `INFRA_LOCAL_MODULES=true`, but production apply remains blocked by policy until approved.

## Cost Posture

Current low-traffic estimate:

| Scenario | Expected monthly cost |
| --- | ---: |
| Staging only, no NAT Gateway | `$65-$90` |
| Production only, one NAT Gateway | `$115-$200` |
| Staging + production, staging public Fargate and production NAT | `$180-$290` |

NAT Gateway is the largest optional cost lever. It is avoided in staging and enabled by default in production because production ECS tasks run privately and the backend must call public third-party APIs. See `docs/design/aws-cost-plan.md`.

## Account Foundation

Use four AWS accounts under AWS Organizations:

```text
UnitSync Management Account
UnitSync Shared Account
UnitSync Staging Account
UnitSync Production Account
```

Staging and production should not share an AWS account. This prevents accidental cross-environment access and keeps budgets, state, IAM, quotas, and data isolated.

Initial bootstrap creates one state backend per infrastructure account. Create the shared and production state backends early even though production workload resources are not applied yet:

```text
us-tfstate-shared-ap-south-1-reg-01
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
3. Create the S3 state bucket.
4. Migrate bootstrap state into S3 if desired.
5. Initialize and plan `envs/shared/registry`.
6. Build and apply staging stack by stack.
7. Bootstrap the production account state bucket.
8. Tag a stable module release.
9. Plan production from the tag.
10. Apply production only after explicit approval.

## Resource Roadmap

### Network

- VPC
- public/private subnets
- internet gateway
- route tables
- security groups for ALB, backend, Postgres, and Redis
- staging: public ECS app subnets without NAT Gateway
- production: private ECS app subnets with NAT Gateway egress by default

### Data

- RDS Postgres
- ElastiCache Redis
- private subnet groups
- destructive-change protection on stateful resources
- PostgreSQL target is the latest RDS-supported major in `ap-south-1`, with PostgreSQL 18 preferred if available.
- Cache target is Valkey latest major if compatible, otherwise Redis OSS 7.x.

### Shared Registry

- ECR backend repository
- Image scanning configuration
- Lifecycle policy for untagged and old images

### Compute

- SQS outbound queue and DLQ
- Secrets Manager backend runtime secret, with values managed manually or through a controlled deploy process
- SSM Parameter Store names for non-secret backend runtime config
- ALB and target group
- ECS Fargate cluster, task definition, service, and IAM roles
- staging ECS tasks use public subnets with public IPs and inbound only from ALB
- production ECS tasks use private subnets with no public IPs

### Frontends

- CAC S3 + CloudFront SPA on wildcard tenant hostnames
- Platform Admin S3 + CloudFront SPA
- Docs site S3 + CloudFront static site
- DNS target outputs for the shared-account Route 53 stack
- No ownership of the apex marketing records unless explicitly changed later

### Storage

- Media S3 bucket
- Upload originals S3 bucket
- Generated reports S3 bucket
- Bucket encryption, lifecycle rules, and backend IAM permissions

### Observability

- CloudWatch log groups
- baseline CloudWatch alarms
- SNS alert topic
- alert delivery Lambda placeholders packaged from repo-owned source files
- EventBridge schedule for app alert runner
- Secrets Manager or SSM references for observability credentials and non-secret config

## Current Constraint

The scaffold intentionally defines contracts first. Atomic modules currently contain input/output shells; AWS resource implementation should proceed one stack at a time, starting with `modules/network`.
