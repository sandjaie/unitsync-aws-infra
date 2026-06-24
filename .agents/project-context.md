# Project Context

## Product Shape

UnitSync is a multi-tenant application. CAC tenant communities resolve by hostname:

- Staging CAC tenants: `*.stg.unitsync.one`
- Production CAC tenants: `*.app.unitsync.one`

Reserved labels include `api`, `platform`, `docs`, `www`, `admin`, `support`, `status`, `app`, and `stg`.

Primary surfaces:

| Surface             | Staging                     | Production              |
| ------------------- | --------------------------- | ----------------------- |
| Backend API         | `api.stg.unitsync.one`      | `api.unitsync.one`      |
| CAC tenant frontend | `*.stg.unitsync.one`        | `*.app.unitsync.one`    |
| Platform portal     | `platform.stg.unitsync.one` | `platform.unitsync.one` |
| Docs site           | `docs.stg.unitsync.one`     | `docs.unitsync.one`     |

## AWS Accounts

Use four AWS accounts:

| Account                            | Account ID     | Responsibility                                                        |
| ---------------------------------- | -------------- | --------------------------------------------------------------------- |
| Management (`unitsync-management`) | `793477409586` | AWS Organizations, billing, IAM Identity Center                       |
| Shared (`unitsync-shared`)         | `494506752611` | Route 53 hosted zone, shared ECR repository, future shared primitives |
| Staging (`unitsync-staging`)       | `928747699841` | All `stg` workload resources and staging state                        |
| Production (`unitsync-production`) | `982503294631` | All `prod` workload resources and production state                    |

Root user emails (unique per account; daily access uses IAM Identity Center user `sandjaie.ravi` with `sandjaie.ravi@unitsync.one`; AWS access portal: `https://d-9f675509dc.awsapps.com/start/#/`):

| Account    | Root email                          |
| ---------- | ----------------------------------- |
| Management | `sandjaie.ravi@unitsync.one`        |
| Shared     | `sandjaie.ravi+shared@unitsync.one` |
| Staging    | `sandjaie.ravi+stg@unitsync.one`    |
| Production | `sandjaie.ravi+prod@unitsync.one`   |

See `docs/design/aws-account-foundation.md` for signup order and root-user guardrails.

Production workload resources must not be applied without explicit user approval.

## State Backends

Expected state buckets:

```text
us-tfstate-shared-ap-south-1-reg-01
us-tfstate-stg-ap-south-1-reg-01
us-tfstate-prod-ap-south-1-reg-01
```

`root.hcl` uses OpenTofu S3-native locking with `use_lockfile = true`. This requires OpenTofu `>= 1.10` and should not be operated with Terraform CLI.

## Stack Ownership

Shared stack:

- `envs/shared/registry` -> one ECR backend repository for all environments.

Workload stacks:

- `network`: VPC, subnets, route tables, NAT choice, security groups.
- `certificates`: ACM certs in `ap-south-1` and `us-east-1`.
- `postgres`: RDS PostgreSQL.
- `cache`: ElastiCache Valkey/Redis.
- `storage`: S3 media/uploads/reports buckets.
- `messaging`: SQS and DLQ.
- `app-config`: Secrets Manager backend runtime secret and SSM non-secret config parameter names.
- `ingress`: ALB and target group.
- `backend-service`: ECS Fargate runtime and task IAM.
- `frontend-cac`: CAC S3 + CloudFront.
- `frontend-platform`: Platform S3 + CloudFront.
- `frontend-docs`: Docs S3 + CloudFront.
- `observability`: CloudWatch, SNS, EventBridge, Lambda placeholders.

## Cost-Sensitive Decisions

- Staging avoids NAT Gateway by placing Fargate tasks in public app subnets with public IPs.
- Staging backend inbound must be ALB-only through security groups.
- Production uses private app subnets and NAT Gateway by default.
- Avoid adding VPC endpoints by default unless the cost/security tradeoff is intentionally revisited.

## Shared ECR Contract

The shared registry stack accepts `pull_account_ids` through `envs/shared/env.hcl`.

After AWS account IDs exist, fill `ecr_pull_account_ids` with staging and production account IDs so the ECR repository policy can allow cross-account ECS pulls.

Environment rollout is controlled by the ECS task definition image tag or digest, not by separate ECR repositories.
