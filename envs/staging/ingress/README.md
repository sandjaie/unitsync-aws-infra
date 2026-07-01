# ingress (staging)

Application Load Balancer and backend target group for `api.stg.unitsync.one`.

Publishes the `api.stg.unitsync.one` A alias in the shared-account Route 53 hosted zone (replacing the temporary DigitalOcean bridge wildcard match). Requires `unitsync-shared-admin` profile access on apply.

<!-- BEGIN_STACK_DOCS -->
## Depends on

- `staging/certificates` — `api_certificate_arn`
- `staging/network` — `alb_sg_id`, `public_subnet_ids`, `vpc_id`

## Downstream

`backend-service`, `observability`.

## Outputs

| Output | Description |
| --- | --- |
| `alb_arn_suffix` | ALB ARN suffix for CloudWatch metrics. |
| `alb_dns_name` | ALB DNS name. |
| `alb_zone_id` | ALB Route 53 zone ID. |
| `dns_target` | API DNS alias published (or intended) in the shared hosted zone. |
| `target_group_arn` | Backend target group ARN. |
| `target_group_arn_suffix` | Backend target group ARN suffix for CloudWatch metrics. |

## Apply

```bash
cd envs/staging/ingress
terragrunt plan
terragrunt apply
```

## Live values

```bash
terragrunt output
```

Do not commit output snapshots. See [aws-architecture-implementation-guide.md](../../../docs/guides/aws-architecture-implementation-guide.md).
<!-- END_STACK_DOCS -->
