# postgres (production)

RDS PostgreSQL for the backend application.

**Not applied yet.** First production apply must use PostgreSQL major 18.

Engine version comes from `envs/production/env.hcl`:

```hcl
postgres_engine_version = "18.4"
```

Prefer the latest RDS-supported 18.x in `ap-south-1` at apply time. `modules/rds` rejects production `engine_version` values with major < 18.

Staging remains on major 16 until an intentional upgrade; do not copy staging’s version into production.

<!-- BEGIN_STACK_DOCS -->
## Depends on

- `production/network` — `database_sg_id`, `private_subnet_ids`, `vpc_id`

## Downstream

`app-config`, `backend-service`.

## Outputs

| Output | Description |
| --- | --- |
| `database_endpoint` | Postgres endpoint. |
| `database_password_secret_arn` | Secrets Manager secret ARN for the RDS managed master user password. |
| `database_port` | Postgres port. |

## Apply

Production apply requires explicit approval (`AGENTS.md`).

```bash
cd envs/production/postgres
terragrunt plan
# only after explicit production apply approval:
terragrunt apply
```

## Live values

```bash
terragrunt output
```

Do not commit output snapshots. See [aws-architecture-implementation-guide.md](../../../docs/guides/aws-architecture-implementation-guide.md).
<!-- END_STACK_DOCS -->
