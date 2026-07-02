<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_aws_region"></a> [aws\_region](#input\_aws\_region) | AWS region for this environment. | `string` | n/a | yes |
| <a name="input_backend_log_group_arn"></a> [backend\_log\_group\_arn](#input\_backend\_log\_group\_arn) | CloudWatch log group ARN for the backend service. | `string` | n/a | yes |
| <a name="input_backend_task_definition_arn_pattern"></a> [backend\_task\_definition\_arn\_pattern](#input\_backend\_task\_definition\_arn\_pattern) | Task definition ARN pattern for the backend family (include :* suffix). | `string` | n/a | yes |
| <a name="input_cloudfront_distribution_arns"></a> [cloudfront\_distribution\_arns](#input\_cloudfront\_distribution\_arns) | CloudFront distribution ARNs for invalidation. Omit (empty list) until distributions exist. | `list(string)` | `[]` | no |
| <a name="input_ecr_repository_arns"></a> [ecr\_repository\_arns](#input\_ecr\_repository\_arns) | ECR repository ARNs the deploy pipeline may push to (shared-account repos). | `list(string)` | n/a | yes |
| <a name="input_ecs_cluster_arn"></a> [ecs\_cluster\_arn](#input\_ecs\_cluster\_arn) | ECS cluster ARN for RunTask and service updates. | `string` | n/a | yes |
| <a name="input_ecs_execution_role_arn"></a> [ecs\_execution\_role\_arn](#input\_ecs\_execution\_role\_arn) | ECS task execution role ARN (iam:PassRole target). | `string` | n/a | yes |
| <a name="input_ecs_service_arn"></a> [ecs\_service\_arn](#input\_ecs\_service\_arn) | Backend ECS service ARN. | `string` | n/a | yes |
| <a name="input_ecs_task_role_arn"></a> [ecs\_task\_role\_arn](#input\_ecs\_task\_role\_arn) | ECS task role ARN (iam:PassRole target). | `string` | n/a | yes |
| <a name="input_enable_frontend_deploy"></a> [enable\_frontend\_deploy](#input\_enable\_frontend\_deploy) | Grant S3 frontend bucket and CloudFront invalidation permissions. Set true after frontend stacks are applied. | `bool` | `false` | no |
| <a name="input_env"></a> [env](#input\_env) | Long environment name. | `string` | n/a | yes |
| <a name="input_env_slug"></a> [env\_slug](#input\_env\_slug) | Short environment slug used in AWS names. | `string` | n/a | yes |
| <a name="input_flyway_task_definition_arn_pattern"></a> [flyway\_task\_definition\_arn\_pattern](#input\_flyway\_task\_definition\_arn\_pattern) | Task definition ARN pattern for the Flyway migrate family (include :* suffix). | `string` | n/a | yes |
| <a name="input_frontend_bucket_object_arns"></a> [frontend\_bucket\_object\_arns](#input\_frontend\_bucket\_object\_arns) | S3 bucket and object ARNs for frontend deploy buckets. | `list(string)` | `[]` | no |
| <a name="input_github_environment"></a> [github\_environment](#input\_github\_environment) | GitHub Environment name used by application deploy jobs. | `string` | n/a | yes |
| <a name="input_github_org"></a> [github\_org](#input\_github\_org) | GitHub organization or user that owns the application repository. | `string` | n/a | yes |
| <a name="input_github_repo"></a> [github\_repo](#input\_github\_repo) | GitHub application repository name. | `string` | n/a | yes |
| <a name="input_name_prefix"></a> [name\_prefix](#input\_name\_prefix) | Common readable name prefix: us-<env>-<region>. | `string` | n/a | yes |
| <a name="input_project_name"></a> [project\_name](#input\_project\_name) | Human-readable project name used in tags. | `string` | n/a | yes |
| <a name="input_project_prefix"></a> [project\_prefix](#input\_project\_prefix) | Short project prefix used in AWS names. | `string` | n/a | yes |
| <a name="input_role_name"></a> [role\_name](#input\_role\_name) | IAM role name that GitHub Actions will assume for app deploys. | `string` | n/a | yes |
| <a name="input_tags"></a> [tags](#input\_tags) | Additional tags applied to resources. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_role_arn"></a> [role\_arn](#output\_role\_arn) | IAM role ARN for application GitHub Actions deploys. |
| <a name="output_role_name"></a> [role\_name](#output\_role\_name) | IAM role name for application GitHub Actions deploys. |
<!-- END_TF_DOCS -->