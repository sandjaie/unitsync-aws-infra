# backend-service (staging)

ECS Fargate cluster, service, and task IAM for the backend API. Includes the Flyway migration task definition.

Run the one-shot Flyway migration ECS task (`*-ecs-task-flyway-migrate-*`) against RDS and confirm success before rolling out the service. See [aws-staging-decisions.md](../../../docs/design/aws-staging-decisions.md) (G5).

Image tags come from `env.hcl`: `backend_image_tag`, `flyway_image_tag`.

**Status (2026-07-01):** both images are now real, pushed tags in the shared registry — `backend_image_tag` = `develop-45d504b` (`backend-api` repository), `flyway_image_tag` = `flyway-v0294-30a27d45` (`migrate` repository). This stack is unblocked for apply once its dependencies (`network`, `certificates`, `postgres`, `cache`, `storage`, `messaging`, `app-config`, `ingress`) are applied and the Flyway migration task run above has succeeded.

<!-- BEGIN_STACK_DOCS -->
## Depends on

- `shared/registry` — `migrate_repository_url`, `repository_url`
- `staging/app-config` — `config_parameter_names`, `config_parameter_prefix`, `database_url_secret_arn`, `runtime_secret_arn`, `runtime_secret_name`
- `staging/cache` — `redis_auth_token_secret_arn`, `redis_endpoint`
- `staging/ingress` — `target_group_arn`
- `staging/messaging` — `queue_arn`, `queue_url`
- `staging/network` — `backend_sg_id`, `backend_subnet_ids`, `vpc_id`
- `staging/postgres` — `database_endpoint`, `database_password_secret_arn`
- `staging/storage` — `media_bucket_name`, `reports_bucket_name`, `uploads_bucket_name`

## Downstream

`observability`.

## Outputs

| Output | Description |
| --- | --- |
| `ecs_cluster_name` | ECS cluster name. |
| `ecs_service_name` | ECS service name. |

## Apply

```bash
cd envs/staging/backend-service
terragrunt plan
terragrunt apply
```

## Live values

```bash
terragrunt output
```

Do not commit output snapshots. See [aws-architecture-implementation-guide.md](../../../docs/guides/aws-architecture-implementation-guide.md).
<!-- END_STACK_DOCS -->
