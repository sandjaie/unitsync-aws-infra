# observability (staging)

CloudWatch alarms, SNS alerts topic, and EventBridge/Lambda placeholders for infrastructure monitoring.

Subscribe operators to `alerts_topic_arn` after apply.

<!-- BEGIN_STACK_DOCS -->
## Depends on

- `staging/backend-service` — `ecs_cluster_name`, `ecs_service_name`
- `staging/ingress` — `alb_arn_suffix`, `target_group_arn_suffix`

## Downstream

None within this environment.

## Outputs

| Output | Description |
| --- | --- |
| `alerts_topic_arn` | SNS topic ARN for infrastructure alerts. |

## Apply

```bash
cd envs/staging/observability
terragrunt plan
terragrunt apply
```

## Live values

```bash
terragrunt output
```

Do not commit output snapshots. See [aws-architecture-implementation-guide.md](../../../docs/guides/aws-architecture-implementation-guide.md).
<!-- END_STACK_DOCS -->
