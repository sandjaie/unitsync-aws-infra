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
| Community Admin Console / CAC | `community-admin/` | S3 + CloudFront static SPA |
| Platform Admin | `platform-admin/` | S3 + CloudFront static SPA |
| Guard | separate native Android app | Direct API calls to ALB/backend |
| Docs site | `docs-site/` | Not part of day-one AWS app runtime unless explicitly added |

The Guard PWA path is obsolete for this AWS design. Do not provision Guard S3 buckets or Guard CloudFront distributions.

## Foundation

| Component | AWS services |
| --- | --- |
| State backend | S3, KMS |
| CI identity | IAM OIDC provider, IAM roles |
| DNS ownership | Route 53 |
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

Day-one recommendation:

- Two AZ-ready layout from the start.
- Public subnets for ALB.
- Private subnets for RDS and cache.
- Fargate placement can start public with strict security groups to avoid NAT cost, or private if the budget accepts NAT Gateway or VPC endpoints.

The final public/private Fargate choice should be made before implementing `modules/network` because it changes route tables and endpoint needs.

## Backend Compute

| Need | AWS service |
| --- | --- |
| Container registry | ECR |
| Runtime | ECS Fargate |
| Public HTTPS ingress | ALB |
| Health routing | Target group |
| Runtime IAM | ECS task role |
| Image/log/secrets IAM | ECS execution role |
| Logs | CloudWatch Logs |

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
| DNS | Route 53 |

Day-one distributions:

- CAC: `cac.stg.unitsync.one`, `cac.unitsync.one`.
- Platform Admin: `platform.stg.unitsync.one`, `platform.unitsync.one`.

CloudFront ACM certificates must be created in `us-east-1`.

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
| Encrypted config values | SSM Parameter Store SecureString |
| Secret read access | IAM task role policy |

Path pattern:

```text
/unitsync/<env>/backend/database_url
/unitsync/<env>/backend/redis_url
/unitsync/<env>/whatsapp/meta_access_token
/unitsync/<env>/observability/sentry_dsn_backend
```

IaC creates parameter slots. Operators set real values manually.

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

## CI/CD

| Need | Tool/service |
| --- | --- |
| IaC validation | GitHub Actions |
| AWS auth | GitHub OIDC |
| Static checks | OpenTofu fmt, Terragrunt HCL validate, TFLint, Trivy |
| Backend image | Docker build to ECR |
| Frontend deploy | Build Vite dist, sync to S3, invalidate CloudFront |

Initial CI in this infra repo validates only. Application deploy workflows can live in the core repo later and assume environment-scoped deploy roles.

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
2. Bootstrap state and CI roles.
3. Naming helper locals.
4. Network module.
5. Data modules.
6. Compute modules.
7. Frontend modules.
8. Observability modules.
9. Staging apply and smoke test.
10. Production plan from git tag.
11. Production apply only after explicit approval.
