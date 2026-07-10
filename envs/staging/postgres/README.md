# postgres (staging)

RDS PostgreSQL for the backend application.

Engine version is pinned in `envs/staging/env.hcl` as `postgres_engine_version` (major 16 today). Production first-apply must use major 18 — see `envs/production/env.hcl`.

Run the Flyway migration task after this stack is applied and before gating the backend rollout. See [aws-staging-decisions.md](../../../docs/design/aws-staging-decisions.md) (G5).

<!-- BEGIN_STACK_DOCS -->
## Depends on

- `staging/network` — `database_sg_id`, `private_subnet_ids`, `vpc_id`

## Downstream

`app-config`, `backend-service`.

## Outputs

| Output | Description |
| --- | --- |
| `database_endpoint` | Postgres endpoint. |
| `database_password_secret_arn` | Secrets Manager secret ARN for the RDS managed master user password. |
| `database_port` | Postgres port. |

## Apply

```bash
cd envs/staging/postgres
terragrunt plan
terragrunt apply
```

## Live values

```bash
terragrunt output
```

Do not commit output snapshots. See [aws-architecture-implementation-guide.md](../../../docs/guides/aws-architecture-implementation-guide.md).
<!-- END_STACK_DOCS -->
