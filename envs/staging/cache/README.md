# cache (staging)

ElastiCache Valkey (Redis-compatible) for backend session and cache use.

<!-- BEGIN_STACK_DOCS -->
## Depends on

- `staging/network` — `private_subnet_ids`, `redis_sg_id`, `vpc_id`

## Downstream

`backend-service`.

## Outputs

| Output | Description |
| --- | --- |
| `redis_auth_token_secret_arn` | Secrets Manager secret ARN containing the Valkey auth token. |
| `redis_endpoint` | Redis endpoint. |
| `redis_port` | Redis port. |

## Apply

```bash
cd envs/staging/cache
terragrunt plan
terragrunt apply
```

## Live values

```bash
terragrunt output
```

Do not commit output snapshots. See [aws-architecture-implementation-guide.md](../../../docs/guides/aws-architecture-implementation-guide.md).
<!-- END_STACK_DOCS -->
