# network (staging)

VPC, subnets, route tables, NAT (disabled in staging), and security groups for ALB, ECS backend, RDS, and Valkey.

Staging places Fargate tasks in **public** app subnets with `assign_public_ip = true` to avoid NAT Gateway cost. Backend inbound is ALB-only via security groups.

<!-- BEGIN_STACK_DOCS -->
## Depends on

None — first workload stack after shared bootstrap and registry.

## Downstream

`backend-service`, `cache`, `ingress`, `postgres`.

## Outputs

| Output | Description |
| --- | --- |
| `alb_sg_id` | ALB security group ID. |
| `backend_sg_id` | Backend service security group ID. |
| `backend_subnet_ids` | Subnet IDs selected for backend ECS tasks. |
| `database_sg_id` | Database security group ID. |
| `private_subnet_ids` | Private subnet IDs. |
| `public_subnet_ids` | Public subnet IDs. |
| `redis_sg_id` | Redis security group ID. |
| `vpc_id` | VPC ID. |

## Apply

```bash
cd envs/staging/network
terragrunt plan
terragrunt apply
```

## Live values

```bash
terragrunt output
```

Do not commit output snapshots. See [aws-architecture-implementation-guide.md](../../../docs/guides/aws-architecture-implementation-guide.md).
<!-- END_STACK_DOCS -->
