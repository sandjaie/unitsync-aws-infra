# UnitSync AWS Naming Conventions

**Status:** Draft locked for scaffold implementation  
**Date:** 2026-06-20

## Environment Slugs

| Environment | Slug |
| --- | --- |
| `staging` | `stg` |
| `production` | `prod` |
| cross-environment shared infrastructure | `shared` |

Use the long name for folder paths and human-readable docs. Use the slug in AWS resource names, tags, and state keys where a compact name is needed. `shared` is reserved for resources that are not owned by staging or production, such as the common ECR registry.

## Project Prefix

Use `us` as the short project prefix in AWS resource names.

`us` means UnitSync. Keep the full product name in tags:

```hcl
Project     = "us"
ProjectName = "UnitSync"
```

## Regions

Use the full AWS region name in readable resource names:

```text
ap-south-1
us-east-1
```

`ap-south-1` is the primary application region. `us-east-1` is used only where AWS requires it, especially CloudFront ACM certificates.

## Resource Name Pattern

Base pattern:

```text
us-<env>-<region>-<resource>-<purpose>-<scope>-<nn>
```

Where:

- `us` is the UnitSync project prefix.
- `env` is `stg` or `prod`.
- `region` is the full AWS region, for example `ap-south-1`.
- `resource` is a readable AWS resource kind, for example `vpc`, `subnet`, `sec-grp`, or `ecs-service`.
- `purpose` explains what the resource is for.
- `scope` is `reg` for regional resources, `gbl` for global resources, or the AZ letter for zonal resources.
- `nn` is a two-digit sequence starting at `01`.

Staging examples:

```text
us-stg-ap-south-1-vpc-main-reg-01
us-stg-ap-south-1-subnet-public-a-01
us-stg-ap-south-1-subnet-public-b-01
us-stg-ap-south-1-subnet-private-app-a-01
us-stg-ap-south-1-subnet-private-app-b-01
us-stg-ap-south-1-subnet-private-data-a-01
us-stg-ap-south-1-subnet-private-data-b-01
us-stg-ap-south-1-route-table-public-reg-01
us-stg-ap-south-1-route-table-private-app-a-01
us-stg-ap-south-1-route-table-private-data-a-01
us-stg-ap-south-1-sec-grp-alb-public-reg-01
us-stg-ap-south-1-sec-grp-ecs-backend-reg-01
us-stg-ap-south-1-sec-grp-rds-postgres-reg-01
us-stg-ap-south-1-sec-grp-cache-core-reg-01
us-stg-ap-south-1-ecs-cluster-main-reg-01
us-stg-ap-south-1-ecs-service-backend-api-reg-01
us-stg-ap-south-1-rds-postgres-core-reg-01
us-stg-ap-south-1-elasticache-valkey-core-reg-01
us-stg-ap-south-1-sqs-whatsapp-outbound-reg-01
us-shared-ap-south-1-ecr-repository-backend-api-reg-01
us-stg-ap-south-1-s3-media-reg-01
us-stg-ap-south-1-s3-uploads-reg-01
us-stg-ap-south-1-s3-reports-reg-01
us-stg-ap-south-1-certificate-api-reg-01
us-stg-us-east-1-certificate-cac-gbl-01
us-stg-us-east-1-certificate-docs-gbl-01
```

Production examples follow the same shape:

```text
us-prod-ap-south-1-vpc-main-reg-01
us-prod-ap-south-1-subnet-public-a-01
us-prod-ap-south-1-sec-grp-alb-public-reg-01
us-prod-ap-south-1-ecs-service-backend-api-reg-01
us-prod-ap-south-1-rds-postgres-core-reg-01
```

Globally unique resources also use the `us` prefix:

```text
us-tfstate-stg-ap-south-1-reg-01
us-tfstate-shared-ap-south-1-reg-01
us-stg-ap-south-1-s3-cac-gbl-01
us-stg-ap-south-1-s3-platform-admin-gbl-01
us-stg-ap-south-1-s3-docs-gbl-01
us-stg-ap-south-1-s3-media-reg-01
```

## Resource Vocabulary

Use readable resource words. Avoid over-compressed names like `subpub`, `sgalb`, or `ecssvcapi`.

| Resource | Name segment |
| --- | --- |
| VPC | `vpc` |
| Subnet | `subnet` |
| Route table | `route-table` |
| Internet gateway | `internet-gateway` |
| NAT gateway | `nat-gateway` |
| Security group | `sec-grp` |
| Application Load Balancer | `load-balancer` |
| Target group | `target-group` |
| ECS cluster | `ecs-cluster` |
| ECS service | `ecs-service` |
| ECS task definition family | `ecs-task` |
| ECR repository | `ecr-repository` |
| RDS PostgreSQL instance | `rds-postgres` |
| RDS subnet group | `rds-subnet-group` |
| RDS parameter group | `rds-parameter-group` |
| ElastiCache Valkey | `elasticache-valkey` |
| ElastiCache Redis | `elasticache-redis` |
| SQS queue | `sqs` |
| SQS DLQ | `sqs-dlq` |
| S3 bucket | `s3` in tags; bucket name follows the global name pattern |
| CloudFront distribution | `cloudfront` |
| ACM certificate | `certificate` |
| Secrets Manager secret | `secrets-manager` |
| SSM parameter | `ssm-parameter` |
| CloudWatch log group | `log-group` |
| SNS topic | `sns-topic` |
| Lambda function | `lambda` |
| EventBridge rule/schedule | `eventbridge` |
| IAM role | `iam-role` |
| IAM policy | `iam-policy` |
| KMS key | `kms-key` |

## AWS Name Length Exceptions

Some AWS resources have strict physical name limits. For those, use a short physical name and preserve the full readable name in tags.

| Resource | Physical name | FullName tag |
| --- | --- | --- |
| ALB | `us-stg-api-alb-01` | `us-stg-ap-south-1-load-balancer-api-public-reg-01` |
| Target group | `us-stg-api-tg-01` | `us-stg-ap-south-1-target-group-backend-api-reg-01` |
| Production ALB | `us-prod-api-alb-01` | `us-prod-ap-south-1-load-balancer-api-public-reg-01` |
| Production target group | `us-prod-api-tg-01` | `us-prod-ap-south-1-target-group-backend-api-reg-01` |

Use the same exception pattern only when a service limit requires it.

## Tagging

Every resource that supports tags should receive the common tags from `root.hcl`:

```hcl
Project     = "us"
ProjectName = "UnitSync"
Environment = "staging" # or production
Env         = "stg"     # or prod
Region      = "ap-south-1"
ManagedBy   = "opentofu"
Repo        = "unitsync-aws-infra"
FullName    = "us-stg-ap-south-1-sec-grp-alb-public-reg-01"
```

Module-specific tags may add:

```hcl
Stack     = "network"
Component = "alb"
App       = "backend"
DataClass = "restricted"
```

## Secrets and Config Names

Secrets Manager names should use the environment slug:

```text
/us/stg/backend/runtime
/us/prod/backend/runtime
```

SSM Parameter Store paths should use the environment slug and should contain non-secret config only:

```text
/us/stg/backend/config/BASE_DOMAIN
/us/stg/backend/config/LOG_LEVEL
/us/prod/backend/config/BASE_DOMAIN
```

IaC owns names, types, descriptions, and read permissions. Secret values are set manually in Secrets Manager or through a controlled deploy process. Do not store ECS AWS access keys in either service; use the task role.

## DNS Names

Staging:

```text
api.stg.unitsync.one
*.stg.unitsync.one
greenvalley.stg.unitsync.one
lakepark.stg.unitsync.one
platform.stg.unitsync.one
docs-site.stg.unitsync.one
```

Production:

```text
api.unitsync.one
*.app.unitsync.one
greenvalley.app.unitsync.one
lakepark.app.unitsync.one
platform.unitsync.one
docs-site.unitsync.one
```

CAC tenant community slugs are subdomain labels. Reserve platform-owned labels such as `api`, `platform`, `docs`, `docs-site`, `www`, `admin`, `support`, and `status` so they cannot be created as tenant slugs.

The Guard Android app calls the backend API directly and does not need a CloudFront or S3 frontend.
