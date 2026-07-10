# UnitSync AWS Architecture Implementation Guide

**Status:** Planning runbook  
**Date:** 2026-06-20  
**IaC:** OpenTofu + Terragrunt  
**Primary region:** `ap-south-1`  
**CloudFront certificate region:** `us-east-1`

This guide explains how we will implement UnitSync on AWS phase by phase, starting with AWS account creation and ending with staging rollout and production promotion.

Production infrastructure is scaffolded from day one, but production workload resources must not be applied until explicitly approved.

## Architecture Summary

| Layer              | AWS services                                                   | Stack                                           |
| ------------------ | -------------------------------------------------------------- | ----------------------------------------------- |
| Account foundation | AWS Organizations, IAM Identity Center, Budgets, CloudTrail    | Manual/account setup                            |
| State backend      | S3, KMS                                                        | `bootstrap/`                                    |
| Network            | VPC, subnets, route tables, IGW, NAT for prod, security groups | `network`                                       |
| Certificates       | ACM in `ap-south-1`, ACM in `us-east-1`                        | `certificates`                                  |
| Data               | RDS PostgreSQL                                                 | `postgres`                                      |
| Cache              | ElastiCache Valkey/Redis                                       | `cache`                                         |
| Object storage     | S3 media/uploads/reports buckets                               | `storage`                                       |
| Container registry | ECR                                                            | `shared/registry`                               |
| Queueing           | SQS, DLQ                                                       | `messaging`                                     |
| App config         | Secrets Manager runtime secret + SSM config parameters         | `app-config`                                    |
| API ingress        | ALB, target group                                              | `ingress`                                       |
| Backend runtime    | ECS Fargate, IAM                                               | `backend-service`                               |
| CAC frontend       | S3, CloudFront, OAC                                            | `frontend-cac`                                  |
| Platform frontend  | S3, CloudFront, OAC                                            | `frontend-platform`                             |
| Docs frontend      | S3, CloudFront, OAC                                            | `frontend-docs`                                 |
| DNS                | Route 53 in shared account                                     | shared-account DNS stack/manual until automated |
| Observability      | CloudWatch, SNS, EventBridge, Lambda placeholders              | `observability`                                 |

Stack order:

```text
shared/registry -> network -> certificates -> postgres -> cache -> storage -> messaging -> app-config -> ingress -> backend-service -> frontend-cac -> frontend-platform -> frontend-docs -> observability
```

Domain model:

| Surface         | Staging                     | Production              |
| --------------- | --------------------------- | ----------------------- |
| Backend API     | `api.stg.unitsync.one`      | `api.unitsync.one`      |
| CAC tenants     | `*.stg.unitsync.one`        | `*.app.unitsync.one`    |
| Platform portal | `platform.stg.unitsync.one` | `platform.unitsync.one` |
| Docs site       | `docs-site.stg.unitsync.one`     | `docs-site.unitsync.one`     |

## Phase 0: Local Tooling

Goal: make the operator machine capable of validating and applying the repo.

Required tools:

- OpenTofu `>= 1.10`; current repo target is `>= 1.12.0, < 1.13.0`.
- Terragrunt.
- AWS CLI v2.
- pre-commit.
- TFLint.
- Trivy.
- terraform-docs.

Commands:

```bash
cd /Users/sandjaieravi/infra/unitsync-aws-infra
tofu version
terragrunt --version
aws --version
pre-commit --version
tflint --version
trivy --version
```

Install hooks:

```bash
pre-commit install
pre-commit run --all-files
```

Gate:

- Tool versions are installed.
- `pre-commit run --all-files` passes or known scaffold-only warnings are documented.

## Phase 1: AWS Account Foundation

Goal: create isolated AWS accounts before any workload resource exists.

Create or confirm these AWS accounts under AWS Organizations. The UnitSync AWS Organization currently contains:

| Account name          | Account ID     | Root email                          |
| --------------------- | -------------- | ----------------------------------- |
| `unitsync-management` | `793477409586` | `sandjaie.ravi@unitsync.one`        |
| `unitsync-shared`     | `494506752611` | `sandjaie.ravi+shared@unitsync.one` |
| `unitsync-staging`    | `928747699841` | `sandjaie.ravi+stg@unitsync.one`    |
| `unitsync-production` | `982503294631` | `sandjaie.ravi+prod@unitsync.one`   |

Responsibilities:

| Account    | Responsibility                                                                |
| ---------- | ----------------------------------------------------------------------------- |
| Management | AWS Organizations, billing, IAM Identity Center                               |
| Shared     | Route 53 hosted zone, shared ECR repository, future central audit/log archive |
| Staging    | All `stg` workload resources and staging state                                |
| Production | All `prod` workload resources and production state                            |

Root user emails (one unique address per account; see `docs/design/aws-account-foundation.md`):

| Account    | Root email                          |
| ---------- | ----------------------------------- |
| Management | `sandjaie.ravi@unitsync.one`        |
| Shared     | `sandjaie.ravi+shared@unitsync.one` |
| Staging    | `sandjaie.ravi+stg@unitsync.one`    |
| Production | `sandjaie.ravi+prod@unitsync.one`   |

Manual setup checklist:

1. Enable MFA on root users.
2. Remove or avoid root access keys.
3. Enable IAM Identity Center. **Completed.**
4. Create IAM Identity Center user `sandjaie.ravi` with email `sandjaie.ravi@unitsync.one`. **Completed.**
5. Create admin/read-only groups.
6. Assign admin access to management, shared, and staging.
7. Assign production admin access only when production setup is intentionally started.
8. Enable account alternate contacts.
9. Create AWS Budgets in shared, staging, and production.
10. Enable CloudTrail organization trail if available in the account plan.
11. Enable default EBS encryption in workload accounts.

Recommended AWS CLI profiles:

```text
unitsync-management-admin
unitsync-shared-admin
unitsync-staging-admin
unitsync-production-readonly
unitsync-production-admin
```

Configure SSO with the AWS access portal URL `https://d-9f675509dc.awsapps.com/start/#/`:

```bash
aws configure sso
aws sso login --profile unitsync-staging-admin
aws sts get-caller-identity --profile unitsync-staging-admin
```

Gate:

- `aws sts get-caller-identity` returns the expected account for each profile.
- Budgets exist before long-running resources are applied.
- No application workload will run in the management account.

## Phase 2: Shared DNS Foundation

Goal: decide and prepare DNS ownership before certificate validation.

The primary hosted zone belongs in the shared account.

Expected hosted zones:

| Zone                                  | Account                                 |
| ------------------------------------- | --------------------------------------- |
| `unitsync.one`                        | Shared                                  |
| Optional delegated `stg.unitsync.one` | Shared or delegated to staging later    |
| Optional delegated `app.unitsync.one` | Shared or delegated to production later |

Day-one recommendation:

- Keep hosted zone ownership in the shared account.
- Workload stacks output DNS targets.
- Shared-account DNS process publishes ACM validation records and application aliases.

Reserved tenant labels:

```text
api
platform
docs
docs-site
www
admin
support
status
app
stg
```

Gate:

- Route 53 hosted zone exists in the shared account.
- DNS update responsibility is clear.
- Tenant slug reservation policy is documented in the application.

Do not start the `certificates` apply until this phase is complete. ACM DNS validation depends on records in the shared hosted zone.

## Phase 3: Bootstrap State Backends

Goal: create the S3 state bucket and KMS key in each infrastructure account.

This phase uses local OpenTofu state because the remote backend does not exist yet.

Bootstrap staging:

```bash
cd /Users/sandjaieravi/infra/unitsync-aws-infra/bootstrap
export AWS_PROFILE=unitsync-staging-admin
tofu init
tofu plan -var-file=staging.tfvars.example
tofu apply -var-file=staging.tfvars.example
```

Bootstrap shared before any workload backend service depends on ECR:

```bash
cd /Users/sandjaieravi/infra/unitsync-aws-infra/bootstrap
export AWS_PROFILE=unitsync-shared-admin
tofu init
tofu plan -var-file=shared.tfvars.example
tofu apply -var-file=shared.tfvars.example
```

Bootstrap production state early, but do not apply production workloads:

```bash
cd /Users/sandjaieravi/infra/unitsync-aws-infra/bootstrap
export AWS_PROFILE=unitsync-production-admin
tofu init
tofu plan -var-file=production.tfvars.example
tofu apply -var-file=production.tfvars.example
```

Expected state buckets:

```text
us-tfstate-shared-ap-south-1-reg-01
us-tfstate-stg-ap-south-1-reg-01
us-tfstate-prod-ap-south-1-reg-01
```

Important:

- `root.hcl` uses `use_lockfile = true`.
- This is OpenTofu S3-native locking.
- Do not operate this state with Terraform CLI.

Gate:

- State buckets exist.
- Bucket versioning is enabled.
- Public access is blocked.
- KMS keys exist when enabled per account.

## Phase 4: Implement and Apply `network`

Goal: create the VPC, subnets, routing, and security groups.

Implementation scope for `modules/network`:

- VPC.
- Public subnets across two AZs.
- Private app subnets across two AZs.
- Private data subnets across two AZs.
- Internet Gateway.
- Public route tables.
- Private route tables.
- NAT Gateway for production only by default.
- Security groups:
  - ALB public ingress.
  - ECS backend inbound from ALB only.
  - RDS inbound from backend only.
  - Redis inbound from backend only.

Implementation note:

- Replace placeholder `null` and `[]` outputs at the same time as resources are added.
- Downstream stacks require real `vpc_id`, subnet IDs, and security group IDs.
- Do not implement network resources first and leave outputs for later; `postgres`, `cache`, `ingress`, `backend-service`, and `observability` depend on those outputs.

Staging decisions:

- ECS tasks run in public app subnets.
- `assign_public_ip = true`.
- No NAT Gateway.
- Backend security group allows inbound only from ALB.

Production decisions:

- ECS tasks run in private app subnets.
- `assign_public_ip = false`.
- NAT Gateway enabled by default.

Plan staging:

```bash
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/staging/network
export AWS_PROFILE=unitsync-staging-admin
terragrunt init
terragrunt plan
```

Apply staging:

```bash
terragrunt apply
```

Production plan only:

```bash
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/production/network
export AWS_PROFILE=unitsync-production-admin
INFRA_LOCAL_MODULES=true terragrunt plan
```

Gate:

- Staging VPC and subnets exist.
- Security groups have least-privilege inbound rules.
- Network outputs include `vpc_id`, subnet IDs, and security group IDs.
- Production is planned only, not applied.

## Phase 5: Implement and Apply `certificates`

Goal: create TLS certificates before ALB and CloudFront distributions need them.

Implementation scope for `modules/certificates`:

- API certificate in `ap-south-1`.
- CAC wildcard certificate in `us-east-1`.
- Platform certificate in `us-east-1`.
- Docs certificate in `us-east-1`.
- DNS validation options as outputs for the shared-account DNS process.

Implementation note:

- Replace placeholder ARN outputs at the same time as ACM resources are added.
- `ingress` depends on the API certificate ARN.
- `frontend-cac`, `frontend-platform`, and `frontend-docs` depend on CloudFront certificate ARNs.
- The `aws.cloudfront` provider alias lives in `wrappers/certificates/provider_cloudfront.tf`.
- Do not name this file `provider.tf`; root Terragrunt generates the default provider at that path.

Staging certificates:

```text
api.stg.unitsync.one
*.stg.unitsync.one
platform.stg.unitsync.one
docs-site.stg.unitsync.one
```

Production certificates:

```text
api.unitsync.one
*.app.unitsync.one
platform.unitsync.one
docs-site.unitsync.one
```

Plan and apply staging certificates:

```bash
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/staging/certificates
export AWS_PROFILE=unitsync-staging-admin
terragrunt init
terragrunt plan
terragrunt apply
```

Then publish ACM validation records from the shared account.

**ACM console regions:** the API cert appears only in `ap-south-1`. CloudFront certs
(CAC, platform, docs site) appear only in `us-east-1`. If `docs_domain_name`
changes, re-apply this stack, publish the new `docs` validation CNAME, wait for
`ISSUED`, then apply `frontend-docs`.

Gate:

- ACM certificates are issued.
- CloudFront certificates are in `us-east-1`.
- API certificate is in `ap-south-1`.
- Certificate validation records are controlled by shared DNS.

## Phase 6: Implement and Apply `postgres`

Goal: create stateful backend dependencies.

Implementation scope:

RDS PostgreSQL:

- DB subnet group using private data subnets.
- PostgreSQL latest supported major in `ap-south-1`; preferred target is PostgreSQL 18 if available.
- Production first apply is gated to major 18+ via `postgres_engine_version` in `envs/production/env.hcl` (currently `18.4`) and a module validation. Staging stays on major 16 until upgraded intentionally.
- Encrypted storage.
- Automated backups.
- `publicly_accessible = false`.
- `deletion_protection` or `prevent_destroy` for production.

Implementation note:

- Add lifecycle protection when the actual `aws_db_instance` resource is created.
- Use `prevent_destroy` and/or RDS deletion protection for production stateful resources.
- Review every production data plan for replacement before apply.

Plan and apply staging:

```bash
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/staging/postgres
export AWS_PROFILE=unitsync-staging-admin
terragrunt init
terragrunt plan
terragrunt apply
```

Production plan only:

```bash
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/production/postgres
export AWS_PROFILE=unitsync-production-admin
INFRA_LOCAL_MODULES=true terragrunt plan
```

Gate:

- RDS endpoint output exists.
- Database is not publicly accessible.
- Backups are enabled.
- Production remains unapplied.

## Phase 7: Implement and Apply `cache`

Goal: create the backend cache without coupling it to Postgres state.

Implementation scope:

- ElastiCache Valkey preferred if compatible.
- Redis OSS 7.x fallback.
- Private subnet group.
- Encryption in transit and at rest if supported by selected engine/class.

Plan and apply staging:

```bash
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/staging/cache
export AWS_PROFILE=unitsync-staging-admin
terragrunt init
terragrunt plan
terragrunt apply
```

Production plan only:

```bash
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/production/cache
export AWS_PROFILE=unitsync-production-admin
INFRA_LOCAL_MODULES=true terragrunt plan
```

Gate:

- Redis/Valkey endpoint output exists.
- Cache is not publicly accessible.
- Production remains unapplied.

## Phase 8: Implement and Apply `storage`

Goal: create app object buckets used by the backend.

Implementation scope:

- Media bucket.
- Upload originals bucket.
- Generated reports bucket.
- Encryption.
- Public access block.
- Lifecycle rules.
- Optional CORS if direct browser uploads are introduced later.

Implementation note:

- Initial storage outputs use local bucket names for scaffold wiring.
- When real `aws_s3_bucket` resources are added, output resource IDs such as `aws_s3_bucket.media.id`.
- The output values should still match the naming convention, but downstream IAM should depend on real resources.

Expected staging buckets:

```text
us-stg-ap-south-1-s3-media-reg-01
us-stg-ap-south-1-s3-uploads-reg-01
us-stg-ap-south-1-s3-reports-reg-01
```

Apply staging:

```bash
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/staging/storage
export AWS_PROFILE=unitsync-staging-admin
terragrunt init
terragrunt plan
terragrunt apply
```

Gate:

- Buckets exist.
- Buckets are private.
- Encryption is enabled.
- Lifecycle rules exist.
- Outputs are available to `backend-service`.

## Phase 9: Implement and Apply Shared `registry`

Goal: create the shared ECR repositories before building and pushing the backend and migrator images.

Implementation scope:

- ECR backend repository (`*-ecr-repository-backend-api-reg-01`).
- ECR migrator repository (`*-ecr-repository-migrate-reg-01`) for the dedicated Flyway migration image (decision G5).
- Image scanning configuration.
- Lifecycle policy for untagged/old images.
- Repository policy or IAM access for staging and production ECS task execution roles.
- `envs/shared/env.hcl` owns `ecr_pull_account_ids`; fill it with staging and production AWS account IDs after account creation.

Apply shared registry:

```bash
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/shared/registry
export AWS_PROFILE=unitsync-shared-admin
terragrunt init
terragrunt plan
terragrunt apply
```

Gate:

- Shared ECR repository URL output exists.
- Backend image push permissions are ready.
- Staging and production pull permissions are represented in the repository policy plan.

## Phase 10: Prepare Backend Artifact

Goal: publish the backend container image before ECS service creation.

This happens in the core repo, not the infra repo.

Expected flow:

1. Build backend Docker image from `~/dev/unitsync/backend`.
2. Push image to the ECR repository created by `shared/registry`.
3. Tag image with immutable version or git SHA.
4. Pass image tag/digest to ECS task definition variables when `backend-service` is implemented.

Gate:

- Backend image exists in ECR.
- Image architecture matches ECS task architecture.
- `/healthz` works inside the container.

## Phase 11: Implement and Apply `messaging`

Goal: create queues independently from the backend service.

Implementation scope:

- SQS WhatsApp outbound queue.
- SQS DLQ.
- Redrive policy.
- Queue encryption if a customer-managed key is selected.

Apply staging:

```bash
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/staging/messaging
export AWS_PROFILE=unitsync-staging-admin
terragrunt init
terragrunt plan
terragrunt apply
```

Gate:

- Queue URL output exists.
- DLQ exists.

## Phase 12: Implement and Apply `app-config`

Goal: create the backend runtime secret contract and non-secret config parameter names independently from ECS service deploys.

Implementation scope:

- Secrets Manager backend runtime secret metadata.
- SSM Parameter Store names for non-secret backend runtime config.
- Descriptions and tags.
- Secret values are set manually or through a controlled deploy process and are not committed to IaC.

Apply staging:

```bash
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/staging/app-config
export AWS_PROFILE=unitsync-staging-admin
terragrunt init
terragrunt plan
terragrunt apply
```

Gate:

- Runtime secret name output exists.
- Config parameter prefix output exists.
- Secret values are not committed to IaC.

## Phase 13: Implement and Apply `ingress`

Goal: create ALB ingress independently from ECS service changes.

Implementation scope:

- ALB.
- HTTPS listener.
- Target group.
- ALB security group is supplied by `network`.

Apply staging:

```bash
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/staging/ingress
export AWS_PROFILE=unitsync-staging-admin
terragrunt init
terragrunt plan
terragrunt apply
```

Gate:

- ALB is active.
- Target group ARN output exists.
- ALB DNS name and zone ID outputs exist for shared DNS.

## Phase 13.5: Build and push the Flyway migrator image (gate)

Goal: make this release's SQL migrations available to the one-shot Flyway task
before applying `backend-service` (decision G5).

Build a dedicated migrator image (Flyway CLI + this release's SQL migration
files, e.g. `FROM flyway/flyway:10` + `COPY sql/ /flyway/sql`) and push it to
the shared `migrate` ECR repository created in Phase 9 (`registry`):

```bash
aws ecr get-login-password --region ap-south-1 | docker login --username AWS --password-stdin <registry-url>
docker build -t <registry-url>/us-shared-ap-south-1-ecr-repository-migrate-reg-01:<tag> .
docker push <registry-url>/us-shared-ap-south-1-ecr-repository-migrate-reg-01:<tag>
```

Set `flyway_image_tag` in `envs/<env>/env.hcl` to `<tag>`. The actual `migrate`
run happens automatically during the Phase 14 apply (see below) — this phase
only needs to make the image available beforehand.

Gate:

- The migrator image is pushed with a concrete, immutable tag (never `latest`).
- `flyway_image_tag` is updated alongside `backend_image_tag` whenever the
  release changes the schema.

## Phase 14: Implement and Apply `backend-service`

Goal: create the backend runtime and wire it to independently managed ingress, registry, messaging, app-config, data, cache, and storage outputs.

Implementation scope:

- ECS cluster.
- ECS task definition.
- ECS service.
- Task execution role.
- Task role with least-privilege access to S3, SQS, Secrets Manager, SSM, logs, RDS, and Redis.
- One-shot Flyway task definition (`${name_prefix}-ecs-task-flyway-migrate-reg-01`),
  seeded by Terraform and owned thereafter by UCT. UCT renders, preflights,
  registers, and runs it via `aws ecs run-task` + wait against RDS **before**
  backend rollout — the service must not take traffic unless `migrate` exits 0.
  The seed definition connects to
  `jdbc:postgresql://<rds-endpoint>:5432/unitsync?sslmode=require` as user `app`;
  the password is injected from the RDS managed master user secret. Subsequent
  container-shape changes live in UCT’s committed specification.
- Runtime consumes `repository_url`, `migrate_repository_url`, `flyway_image_tag`, `queue_url`, `queue_arn`, `runtime_secret_name`, `config_parameter_prefix`, database endpoint, Redis endpoint, bucket names, and target group ARN from upstream stacks. Published stack outputs also include the UCT infrastructure-contract facts (`flyway_log_group_arn`, `task_cpu`, `task_memory`, `container_port`, `assign_public_ip`).

Staging Fargate network:

```text
backend_subnet_ids = public app subnets
assign_public_ip   = true
inbound            = ALB security group only
```

Apply staging:

```bash
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/staging/backend-service
export AWS_PROFILE=unitsync-staging-admin
terragrunt init
terragrunt plan
terragrunt apply
```

Gate:

- ECS service reaches steady state.
- `/healthz` returns success through the ALB.

## Phase 15: Implement and Apply Frontend Units

Goal: create CloudFront/S3 runtime for CAC, Platform Admin, and Docs.

Implementation scope:

- CAC S3 bucket and CloudFront distribution in `frontend-cac`.
- Platform Admin S3 bucket and CloudFront distribution in `frontend-platform`.
- Docs S3 bucket and CloudFront distribution in `frontend-docs`.
- CloudFront OAC.
- Private S3 bucket policies allowing CloudFront only.
- SPA fallback handling for CAC and Platform Admin.
- Static docs handling for Docusaurus.
- Outputs for shared-account DNS records.

Apply staging:

```bash
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/staging/frontend-cac
export AWS_PROFILE=unitsync-staging-admin
terragrunt init
terragrunt plan
terragrunt apply

cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/staging/frontend-platform
terragrunt init
terragrunt plan
terragrunt apply

cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/staging/frontend-docs
export AWS_PROFILE=unitsync-staging-admin
terragrunt init
terragrunt plan
terragrunt apply
```

Then deploy frontend artifacts from the core repo:

```bash
cd /Users/sandjaieravi/dev/unitsync
npm run docs:build
aws s3 sync docs-site/build/ s3://us-stg-ap-south-1-s3-docs-gbl-01/ --delete --profile unitsync-staging-admin
aws cloudfront create-invalidation --distribution-id E2WU0QEFRWE8XP --paths "/*" --profile unitsync-staging-admin
```

Equivalent CAC and Platform Admin deploy processes should build their static artifacts and sync to their S3 origin buckets.

**Staging status (2026-07-05):** `frontend-docs` is applied (`docs-site.stg.unitsync.one`,
bucket `us-stg-ap-south-1-s3-docs-gbl-01`, distribution `E2WU0QEFRWE8XP`). Content
sync from the core repo is still required before the site serves pages (empty origin
returns 403).

Gate:

- Required CloudFront distributions are deployed.
- S3 buckets are private.
- Docs loads at CloudFront domain before DNS alias is published.
- CAC and Platform Admin static assets load from CloudFront.

## Phase 16: Publish Shared DNS Records

Goal: connect public DNS names to ALB and CloudFront.

Current repo state:

- `modules/dns` defines the Route 53 record contract.
- No shared-account Terragrunt stack consumes it yet.
- Until that stack exists, DNS publication is a manual shared-account step after workload stacks output their targets.

Records to publish for staging:

| Name                        | Target                    |
| --------------------------- | ------------------------- |
| `api.stg.unitsync.one`      | API ALB alias             |
| `*.stg.unitsync.one`        | CAC CloudFront alias      |
| `platform.stg.unitsync.one` | Platform CloudFront alias |
| `docs-site.stg.unitsync.one`     | Docs CloudFront alias     |

Records to publish for production later:

| Name                    | Target                    |
| ----------------------- | ------------------------- |
| `api.unitsync.one`      | API ALB alias             |
| `*.app.unitsync.one`    | CAC CloudFront alias      |
| `platform.unitsync.one` | Platform CloudFront alias |
| `docs-site.unitsync.one`     | Docs CloudFront alias     |

Gate:

- DNS records resolve.
- CloudFront alternate domain names are attached.
- CloudFront domain conflict checks are clear.
- TLS certificates match the requested hostnames.

## Phase 17: Implement and Apply `observability`

Goal: create the minimum operational visibility for staging.

Implementation scope

- CloudWatch log groups.
- Log retention policies.
- ALB 5xx alarm.
- ALB unhealthy target alarm.
- ECS running task count alarm.
- RDS CPU/storage/connections alarms.
- DLQ messages alarm.
- SNS alert topic.
- Optional Discord bridge Lambda from repo-owned source package.
- Optional log forwarder Lambda from repo-owned source package.

Apply staging:

```bash
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/staging/observability
export AWS_PROFILE=unitsync-staging-admin
terragrunt init
terragrunt plan
terragrunt apply
```

Gate:

- Log groups receive backend logs.
- Alarms exist.
- Alert topic exists.
- A test alarm can notify the chosen destination.

## Phase 18: Staging Smoke Test

Goal: prove the complete staging system works before production planning.

Smoke checks:

```bash
curl -I https://api.stg.unitsync.one/healthz
curl -I https://platform.stg.unitsync.one
curl -I https://docs-site.stg.unitsync.one
curl -I https://greenvalley.stg.unitsync.one
```

Application checks:

1. Login to Platform Admin.
2. Open a CAC tenant hostname.
3. Confirm tenant is resolved by hostname.
4. Confirm backend can connect to RDS and Redis.
5. Confirm outbound WhatsApp queue can accept a test message.
6. Confirm DLQ alarm is in place.
7. Confirm docs deep links load directly.

Gate:

- Staging is usable end to end.
- Cost alarms are active.
- No public access exists to private buckets or databases.
- Security groups have expected sources only.

## Phase 19: Production Readiness Review

Goal: prepare production without accidentally applying it.

Checklist:

1. Staging has passed smoke tests.
2. Module code has been reviewed.
3. Infra repo is tagged, for example `infra-v0.1.0`.
4. Production `module_ref` points to the reviewed tag.
5. Production budget exists.
6. Production state bucket exists.
7. Shared registry exists and production can pull from it.
8. Production DNS plan is clear.
9. Production backup settings are reviewed.
10. Rollback plan exists.
11. Explicit approval is given.

Production plan commands:

```bash
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/production
export AWS_PROFILE=unitsync-production-admin

cd network && terragrunt plan && cd ..
cd certificates && terragrunt plan && cd ..
cd postgres && terragrunt plan && cd ..
cd cache && terragrunt plan && cd ..
cd storage && terragrunt plan && cd ..
cd messaging && terragrunt plan && cd ..
cd app-config && terragrunt plan && cd ..
cd ingress && terragrunt plan && cd ..
cd backend-service && terragrunt plan && cd ..
cd frontend-cac && terragrunt plan && cd ..
cd frontend-platform && terragrunt plan && cd ..
cd frontend-docs && terragrunt plan && cd ..
cd observability && terragrunt plan && cd ..
```

Gate:

- Production plans are reviewed.
- No unexpected replacement of stateful resources.
- No production apply without explicit approval.

## Phase 20: Production Apply

Goal: apply production only after approval.

Apply order:

```text
shared registry already applied
network
certificates
postgres
cache
storage
messaging
app-config
ingress
backend-service
frontend-cac
frontend-platform
frontend-docs
observability
shared DNS records
application artifact deploys
smoke tests
```

Production apply commands should be executed one stack at a time:

```bash
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/production/network
export AWS_PROFILE=unitsync-production-admin
terragrunt apply
```

Repeat for each stack only after checking the previous stack outputs.

Production gate:

- API health check passes.
- Platform portal loads.
- Docs site loads.
- CAC tenant wildcard works under `*.app.unitsync.one`.
- Observability receives logs and alarms.
- Backups are enabled.

## Per-Stack Command Reference

Staging:

```bash
export AWS_PROFILE=unitsync-shared-admin

cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/shared/registry       && terragrunt plan

export AWS_PROFILE=unitsync-staging-admin

cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/staging/network       && terragrunt plan
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/staging/certificates && terragrunt plan
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/staging/postgres      && terragrunt plan
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/staging/cache         && terragrunt plan
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/staging/storage       && terragrunt plan
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/staging/messaging     && terragrunt plan
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/staging/app-config    && terragrunt plan
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/staging/ingress       && terragrunt plan
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/staging/backend-service && terragrunt plan
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/staging/frontend-cac  && terragrunt plan
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/staging/frontend-platform && terragrunt plan
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/staging/frontend-docs && terragrunt plan
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/staging/observability && terragrunt plan
```

Production plan only until approval:

```bash
export AWS_PROFILE=unitsync-production-admin

cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/production/network       && terragrunt plan
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/production/certificates && terragrunt plan
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/production/postgres      && terragrunt plan
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/production/cache         && terragrunt plan
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/production/storage       && terragrunt plan
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/production/messaging     && terragrunt plan
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/production/app-config    && terragrunt plan
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/production/ingress       && terragrunt plan
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/production/backend-service && terragrunt plan
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/production/frontend-cac  && terragrunt plan
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/production/frontend-platform && terragrunt plan
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/production/frontend-docs && terragrunt plan
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/production/observability && terragrunt plan
```

## Change Control Rules

- Apply staging first.
- Apply one stack at a time.
- Never apply production from local module edits unless explicitly approved.
- Use git tags for production module sources.
- Review every plan before apply.
- Treat RDS, Redis, and S3 as stateful resources.
- Never destroy stateful production resources without a separate written migration plan.
- Keep DNS ownership in the shared account unless a later design explicitly changes it.
