# github-oidc-app-deploy (staging)

Terragrunt stack.

<!-- BEGIN_STACK_DOCS -->
## Depends on

- `shared/registry` — `migrate_repository_arn,`, `repository_arn,`
- `staging/backend-service` — `backend_log_group_arn`, `backend_task_family`, `ecs_cluster_arn`, `ecs_execution_role_arn`, `ecs_service_arn`, `ecs_task_role_arn`, `flyway_task_family`
- `staging/frontend-cac` — `bucket_name,`, `distribution_arn,`
- `staging/frontend-docs` — `bucket_name,`, `distribution_arn,`
- `staging/frontend-platform` — `bucket_name,`, `distribution_arn,`

## Downstream

None within this environment.

## Outputs

| Output | Description |
| --- | --- |
| `role_arn` | IAM role ARN for application GitHub Actions deploys. |
| `role_name` | IAM role name for application GitHub Actions deploys. |

## Apply

```bash
cd envs/staging/github-oidc-app-deploy
terragrunt plan
terragrunt apply
```

## Live values

```bash
terragrunt output
```

Do not commit output snapshots. See [aws-architecture-implementation-guide.md](../../../docs/guides/aws-architecture-implementation-guide.md).
<!-- END_STACK_DOCS -->
