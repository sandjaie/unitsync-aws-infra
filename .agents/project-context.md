# Project Context

## Product Shape

UnitSync is a multi-tenant application. CAC tenant communities resolve by hostname:

- Staging CAC tenants: `*.stg.unitsync.one`
- Production CAC tenants: `*.app.unitsync.one`

Reserved labels include `api`, `platform`, `docs`, `docs-site`, `www`, `admin`, `support`, `status`, `app`, and `stg`.

Primary surfaces:

| Surface             | Staging                     | Production              |
| ------------------- | --------------------------- | ----------------------- |
| Backend API         | `api.stg.unitsync.one`      | `api.unitsync.one`      |
| CAC tenant frontend | `*.stg.unitsync.one`        | `*.app.unitsync.one`    |
| Platform portal     | `platform.stg.unitsync.one` | `platform.unitsync.one` |
| Docs site           | `docs-site.stg.unitsync.one`     | `docs-site.unitsync.one`     |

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
- `envs/shared/artifacts` -> one S3 bucket for uct frontend build tarballs (`frontend/*`).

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

## Shared Artifacts Contract

The shared artifacts stack accepts `artifacts_build_account_ids` and `artifacts_deploy_account_ids` through `envs/shared/env.hcl`.

- Build accounts receive bucket-policy `s3:PutObject` on `frontend/*` only.
- Deploy accounts receive `s3:GetObject` and prefix-scoped `s3:ListBucket` only — never `s3:PutObject`.
- Staging is both build and deploy today. Add production to `artifacts_deploy_account_ids` only in Phase E.

Workload IAM roles in each account must mirror this split (build role writes, deploy role reads).

## Shared ECR Contract

The shared registry stack accepts `pull_account_ids` through `envs/shared/env.hcl`.

After AWS account IDs exist, fill `ecr_pull_account_ids` with staging and production account IDs so the ECR repository policy can allow cross-account ECS pulls.

Environment rollout is controlled by the ECS task definition image tag or digest, not by separate ECR repositories.

## Shared Terragrunt State Read Contract

Staging/production stacks (e.g. `backend-service`) declare a Terragrunt `dependency "registry"` on `envs/shared/registry`. Resolving that dependency reads `shared/registry/tofu.tfstate` from the shared account's state bucket using whatever AWS credentials are active for the current run (mock outputs only cover a missing/unapplied state, not an access-denied error).

The shared bootstrap stack (`bootstrap/shared.tfvars.example`) sets `state_reader_account_ids` to the staging and production account IDs. This adds:

- An S3 bucket policy granting those accounts `s3:GetObject` on `shared/*` keys in `us-tfstate-shared-ap-south-1-reg-01`, plus `s3:ListBucket` on the bucket itself (condition-scoped to the `shared/*` prefix) — OpenTofu's S3 backend requires `ListBucket` on the bucket ARN in addition to `GetObject` on the key, per [the backend docs](https://opentofu.org/docs/language/settings/backends/s3/#s3-bucket-permissions).
- A KMS key policy granting those accounts `kms:Decrypt`/`kms:DescribeKey` (via `s3.ap-south-1.amazonaws.com`) since the shared bucket uses a customer-managed key.

Re-run `tofu apply` for the shared bootstrap stack after changing `state_reader_account_ids`. Staging and production bootstrap stacks leave this list empty; nothing outside the shared account currently needs to read their state cross-account.
