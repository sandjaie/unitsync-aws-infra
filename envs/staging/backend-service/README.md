# backend-service (staging)

ECS Fargate cluster, service, and task IAM for the backend API. Includes the Flyway migration task definition.

Run the one-shot Flyway migration ECS task (`*-ecs-task-flyway-migrate-*`) against RDS and confirm success before rolling out the service. See [aws-staging-decisions.md](../../../docs/design/aws-staging-decisions.md) (G5).

Image tags come from `env.hcl`: `backend_image_tag`, `flyway_image_tag`.

**Blocker (2026-07-01):** `backend_image_tag` now points at a real image (`develop-45d504b`) pushed to the shared `backend-api` ECR repository, but the shared `migrate` ECR repository is still empty — no Flyway image has been built/pushed yet, so `flyway_image_tag` stays at `bootstrap-placeholder`. `modules/ecs-service` gates this stack's ECS rollout on running the Flyway image first, so **do not apply this stack** until `flyway_image_tag` is bumped to a real, pushed tag.

<!-- BEGIN_STACK_DOCS -->
## Depends on

- `shared/registry` — `migrate_repository_url`, `repository_url`
- `staging/app-config` — `config_parameter_names`, `config_parameter_prefix`, `runtime_secret_arn`, `runtime_secret_name`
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
