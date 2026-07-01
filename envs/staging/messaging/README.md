# messaging (staging)

SQS queue (and DLQ) for WhatsApp outbound messages.

<!-- BEGIN_STACK_DOCS -->
## Depends on

None.

## Downstream

`backend-service`.

## Outputs

| Output | Description |
| --- | --- |
| `queue_arn` | WhatsApp outbound queue ARN. |
| `queue_url` | WhatsApp outbound queue URL. |

## Apply

```bash
cd envs/staging/messaging
terragrunt plan
terragrunt apply
```

## Live values

```bash
terragrunt output
```

Do not commit output snapshots. See [aws-architecture-implementation-guide.md](../../../docs/guides/aws-architecture-implementation-guide.md).
<!-- END_STACK_DOCS -->
