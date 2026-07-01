# app-config (staging)

Secrets Manager runtime secret and SSM Parameter Store names for non-secret backend configuration.

Populate secret and parameter values outside this stack after apply (application bootstrap).

<!-- BEGIN_STACK_DOCS -->
## Depends on

- `staging/postgres` — `database_endpoint`, `database_password_secret_arn`

## Downstream

`backend-service`.

## Outputs

| Output | Description |
| --- | --- |
| `config_parameter_names` | SSM Parameter Store names for non-secret backend runtime configuration. |
| `config_parameter_prefix` | SSM Parameter Store prefix for non-secret backend runtime configuration. |
| `database_url_secret_arn` | ARN of the IaC-composed DATABASE_URL secret. |
| `database_url_secret_name` | Secrets Manager name for the IaC-composed DATABASE_URL secret. |
| `non_rotating_secret_keys` | Secret keys that must not be rotated without an application migration. |
| `parameter_prefix` | Deprecated alias for config_parameter_prefix. |
| `runtime_secret_arn` | ARN of the backend runtime Secrets Manager secret. |
| `runtime_secret_full_name` | Readable full name tag for the backend runtime secret. |
| `runtime_secret_keys` | Backend environment variable keys stored in the runtime secret. |
| `runtime_secret_name` | Secrets Manager secret name for backend runtime secrets. |

## Apply

```bash
cd envs/staging/app-config
terragrunt plan
terragrunt apply
```

## Live values

```bash
terragrunt output
```

Do not commit output snapshots. See [aws-architecture-implementation-guide.md](../../../docs/guides/aws-architecture-implementation-guide.md).
<!-- END_STACK_DOCS -->
