# UnitSync AWS Component Inventory

**Status:** Planning  
**Date:** 2026-06-20  
**Primary region:** `ap-south-1`

This document lists the AWS services needed for UnitSync staging and production. The source app repo is `~/dev/unitsync`.

## Application Surfaces

The core repo currently has these deployable surfaces:

| Surface | Repo path | AWS runtime |
| --- | --- | --- |
| Backend API | `backend/` | ECS Fargate from ECR image |
| Community Admin Console / CAC | `community-admin/` | S3 + CloudFront static SPA with tenant hostnames |
| Platform Admin | `platform-admin/` | S3 + CloudFront static SPA |
| Guard | separate native Android app | Direct API calls to ALB/backend |
| Docs site | `docs-site/` | S3 + CloudFront static Docusaurus site |

The Guard PWA path is obsolete for this AWS design. Do not provision Guard S3 buckets or Guard CloudFront distributions.

## Foundation

| Component | AWS services |
| --- | --- |
| State backend | S3, KMS |
| DNS ownership | Route 53 in the shared account |
| TLS | ACM in `ap-south-1` for ALB, ACM in `us-east-1` for CloudFront |
| Audit | CloudTrail |
| Budgets | AWS Budgets |

## Network

| Need | AWS service |
| --- | --- |
| Isolated network | VPC |
| Public ingress | Public subnets |
| Private data plane | Private subnets |
| Internet access | Internet Gateway |
| Routing | Route tables |
| Firewalling | Security groups |

Day-one decision:

- Two AZ-ready layout from the start.
- Public subnets for ALB.
- Private subnets for RDS and cache.
- Staging ECS Fargate tasks run in public app subnets with public IPs to avoid NAT Gateway cost.
- Production ECS Fargate tasks run in private app subnets with no public IPs.
- Production uses NAT Gateway egress by default because the backend needs AWS service access and public third-party APIs.

Private Fargate without NAT would require VPC endpoints for ECR API, ECR Docker, S3, SSM, CloudWatch Logs, and SQS. That endpoint bundle can cost more than one NAT Gateway and still does not cover public third-party APIs, so it is not the default.

## Backend Compute

| Need | AWS service |
| --- | --- |
| Runtime | ECS Fargate |
| Public HTTPS ingress | ALB |
| Health routing | Target group |
| Runtime IAM | ECS task role |
| Image/log/secrets IAM | ECS execution role |
| Logs | CloudWatch Logs |

Container registry is shared infrastructure:

- Use one private ECR repository in the shared account for backend images, plus
  a second private ECR repository for the dedicated Flyway migrator image
  (Flyway CLI + this release's SQL migration files, decision G5).
- Staging and production ECS services consume images from the same repositories by tag or digest. Shared ECR tag mutability is `IMMUTABLE` so a tag always maps to one digest; builds must push unique tags.
- Separate environment rollout is controlled by the ECS task definition image reference, not by separate registries.
- Configure repository lifecycle policy and scan-on-push for both repositories.
- The shared registry stack accepts staging and production account IDs for cross-account pull permissions.

Recommended shared repository names:

```text
us-shared-ap-south-1-ecr-repository-backend-api-reg-01
us-shared-ap-south-1-ecr-repository-migrate-reg-01
```

Frontend build artifacts are shared infrastructure:

- One private S3 bucket in the shared account for UnitSync Control Tower (uct) frontend build tarballs.
- Versioning enabled; SSE-S3; block-all public access.
- Key layout: `frontend/<app>/<ref-slug>-<sha7>-<env>.tar.gz` (write-once).
- Lifecycle: expire objects under `frontend/` after 90 days.
- Bucket policy grants asymmetric cross-account access:
  - Build accounts: `s3:PutObject` on `frontend/*` only.
  - Deploy accounts: `s3:GetObject` and prefix-scoped `s3:ListBucket` on `frontend/*` only — never `s3:PutObject`.
- Staging is both build and deploy today; add production to deploy-only account IDs in Phase E.

Recommended shared artifacts bucket name:

```text
us-shared-ap-south-1-s3-artifacts-reg-01
```

Initial backend shape:

- One ECS cluster per environment.
- One backend service per environment.
- One task initially.
- Fargate platform `LATEST`.
- ARM64 if the app image supports it.
- Health check path: `/healthz`.

## Data

| Need | AWS service |
| --- | --- |
| Primary relational store | RDS PostgreSQL |
| Subnet isolation | DB subnet group |
| DB settings | DB parameter group |
| Backups | RDS automated backups and manual snapshots |
| Encryption | KMS |

Version policy:

- Target PostgreSQL latest major supported by RDS in `ap-south-1`.
- Current desired target is PostgreSQL 18 if available in the selected region and instance class.
- If PostgreSQL 18 is unavailable at implementation time, choose the latest RDS-supported major and record the downgrade reason.
- **Staging (applied):** major 16 via `envs/staging/env.hcl` `postgres_engine_version` (live minor may drift with auto minor upgrades). Do not bump without an intentional upgrade plan.
- **Production (not applied yet):** `envs/production/env.hcl` sets `postgres_engine_version = "18.4"`. The `modules/rds` validation rejects production applies with major < 18.

Baseline:

- Staging and production have separate RDS instances in separate AWS accounts.
- Production has `prevent_destroy`.
- Backups enabled from day one.
- Publicly accessible is `false`.

## Cache

| Need | AWS service |
| --- | --- |
| Flow state/rate limits/session cache | ElastiCache |
| Encryption | KMS / service encryption |

Version policy:

- Prefer Valkey latest major if the Node Redis client and application behavior are compatible.
- Use Redis OSS 7.x if compatibility or AWS service support makes Valkey risky.

This should be decided before implementing `modules/redis`.

## Frontends

| Need | AWS service |
| --- | --- |
| Static artifact storage | S3 |
| CDN/TLS | CloudFront |
| Private origin access | CloudFront OAC |
| SPA routing | CloudFront Function or custom error responses |
| DNS target outputs | Consumed by shared-account Route 53 stack |

Day-one distributions:

- CAC wildcard tenants: `*.stg.unitsync.one`, `*.app.unitsync.one`.
- Platform Admin: `platform.stg.unitsync.one`, `platform.unitsync.one`.
- Docs site: `docs-site.stg.unitsync.one`, `docs-site.unitsync.one`.

CloudFront ACM certificates must be created in `us-east-1`.

Route 53 records should not be created by workload-account frontend stacks. Keep hosted zone ownership in the shared account, then publish records through a shared-account DNS stack or explicit cross-account delegation.

CAC tenancy rules:

- Tenant community slugs become hostnames, for example `greenvalley.stg.unitsync.one` and `lakepark.stg.unitsync.one`.
- `api`, `platform`, `www`, and other platform-owned names are reserved and cannot be tenant slugs.
- The CAC frontend reads the request hostname and the backend resolves that hostname to the tenant/community.
- Wildcard CloudFront aliases and wildcard ACM certificates must be checked for conflicts before apply.

Docs site decision:

- `~/dev/unitsync/docs-site` is Docusaurus and builds static files into `docs-site/build`.
- Runtime should be S3 + CloudFront with OAC, not ECS Fargate.
- `docs.stg.unitsync.one` is a different app on Cloudflare Pages (not this stack).
- Staging infra for `docs-site.stg.unitsync.one` is applied; publish `docs-site/build/` to the docs S3 bucket separately.
- A container image can be used as a CI build image if desired, but the published runtime artifact is the static `build/` directory synced to S3.

## Storage

| Need | AWS service |
| --- | --- |
| Media/photos/attachments | S3 |
| Bulk upload originals | S3 |
| Generated reports | S3 |
| Encryption | S3 SSE-KMS or SSE-S3 |
| Lifecycle | S3 lifecycle rules |

Recommended buckets per environment:

```text
us-<env>-ap-south-1-s3-media-reg-01
us-<env>-ap-south-1-s3-uploads-reg-01
us-<env>-ap-south-1-s3-reports-reg-01
```

Storage is a first-deploy dependency for the backend. Apply `storage` before `backend-service` so the ECS task definition and IAM policy can reference these buckets.

## Queueing

| Need | AWS service |
| --- | --- |
| WhatsApp outbound decoupling | SQS Standard |
| Failed message isolation | SQS DLQ |

Initial queue:

```text
us-<env>-ap-south-1-sqs-whatsapp-outbound-reg-01
us-<env>-ap-south-1-sqs-dlq-whatsapp-outbound-reg-01
```

FIFO is not required for day one because strict ordering is not needed.

## Secrets and Config

| Need | AWS service |
| --- | --- |
| Runtime secrets | AWS Secrets Manager |
| Non-secret runtime config | SSM Parameter Store String |
| Secret read access | IAM task role policy |

Secrets Manager runtime secret pattern:

```text
/us/<env>/backend/runtime
```

Initial backend runtime secret keys:

```text
WHATSAPP_APP_SECRET
WHATSAPP_VERIFY_TOKEN
WHATSAPP_ACCESS_TOKEN
WHATSAPP_APP_ID
WHATSAPP_BUSINESS_ACCOUNT_ID
WHATSAPP_PHONE_NUMBER_ID
PLATFORM_TOTP_ENCRYPTION_KEY
INTERNAL_OPS_TOKEN
DATABASE_URL
MSG91_AUTH_KEY
SENTRY_BACKEND_DSN
```

Database and cache credentials are owned by their service stacks: RDS uses its
managed master user secret, and Valkey creates a cache-owned auth-token secret
that ECS injects as `REDIS_PASSWORD`.

`PLATFORM_TOTP_ENCRYPTION_KEY` must not be rotated without an application migration because it protects enrolled operator TOTP data.

SSM Parameter Store config path pattern:

```text
/us/<env>/backend/config/<ENV_VAR_NAME>
```

IaC owns names, descriptions, and read permissions. Operators set real secret values manually or through a controlled deploy process. Do not store static AWS access keys for ECS tasks; use the ECS task role for AWS service access.

## Observability

| Need | AWS service |
| --- | --- |
| Backend logs | CloudWatch Logs |
| Metrics | CloudWatch metrics |
| Alarms | CloudWatch alarms |
| Notifications | SNS |
| Optional chat bridge | Lambda |
| Scheduled app jobs | EventBridge Scheduler |

Baseline alarms:

- ALB 5xx above threshold.
- ALB unhealthy targets.
- ECS running task count is zero.
- RDS CPU high.
- RDS free storage low.
- RDS connections high.
- Queue DLQ has messages.

Lambda packaging decision:

- Keep the Discord alert bridge and log forwarder as small repo-owned source directories under the observability module.
- Package those sources with IaC, for example using `archive_file`, instead of inline Lambda strings.
- If the alert logic grows into application code, move it to the core repo and deploy it as an external artifact.

## CI/CD

| Need | Tool/service |
| --- | --- |
| IaC validation | pre-commit hooks (local) |
| AWS auth | Local AWS CLI profiles |
| Static checks | OpenTofu fmt, Terragrunt HCL validate, TFLint, Trivy |
| Backend image | Docker build to ECR |
| Frontend deploy | Build Vite dist, sync to S3, invalidate CloudFront |

This infra repo validates locally through pre-commit before commit. Application deployment automation is intentionally deferred; deploy roles can be added later when there is a concrete release process.

## Latest Major Version Policy

Use current/latest major versions where practical, but pin exact versions in lock files once selected:

| Item | Policy |
| --- | --- |
| OpenTofu | Pin current major/minor used locally |
| Terragrunt | Pin current major/minor used locally |
| AWS provider | `~> 6.0`, lock exact provider resolution |
| Node build runtime | Node 24 |
| PostgreSQL | Latest RDS-supported major in `ap-south-1`; target 18 |
| Cache | Prefer Valkey latest major, fall back to Redis OSS 7.x |
| ECS Fargate platform | `LATEST` |
| CloudFront Function runtime | Latest supported runtime |

## Implementation Order

1. Account foundation.
2. Bootstrap state buckets for shared, staging, and production accounts.
3. Naming helper locals.
4. Network module with staging public-Fargate and production private-Fargate contracts.
5. Certificates module with `ap-south-1` ALB certs and `us-east-1` CloudFront certs.
6. Postgres module.
7. Cache module.
8. Storage module.
9. Shared registry module.
10. Shared frontend artifacts bucket module.
11. Messaging and app-config modules.
12. Ingress module.
13. Backend service module.
14. Individual frontend modules: CAC, Platform, Docs.
15. Shared-account DNS module or cross-account DNS workflow.
16. Observability modules.
17. Staging apply and smoke test.
18. Production plan from git tag.
19. Production apply only after explicit approval.
