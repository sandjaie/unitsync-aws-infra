<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_api_public_base_url"></a> [api\_public\_base\_url](#input\_api\_public\_base\_url) | Public base URL for the backend API (e.g. https://api.stg.unitsync.one). Derived from env.hcl, same as base\_domain — see decisions §7 Tier 2. | `string` | n/a | yes |
| <a name="input_assign_public_ip"></a> [assign\_public\_ip](#input\_assign\_public\_ip) | Whether ECS Fargate tasks should receive public IP addresses. | `bool` | n/a | yes |
| <a name="input_aws_region"></a> [aws\_region](#input\_aws\_region) | AWS region for this environment. | `string` | n/a | yes |
| <a name="input_backend_subnet_ids"></a> [backend\_subnet\_ids](#input\_backend\_subnet\_ids) | Subnet IDs selected for backend ECS tasks. | `list(string)` | n/a | yes |
| <a name="input_base_domain"></a> [base\_domain](#input\_base\_domain) | Base domain for the environment. | `string` | n/a | yes |
| <a name="input_config_parameter_names"></a> [config\_parameter\_names](#input\_config\_parameter\_names) | SSM Parameter Store names for non-secret backend runtime configuration, keyed by env var name. | `map(string)` | n/a | yes |
| <a name="input_config_parameter_prefix"></a> [config\_parameter\_prefix](#input\_config\_parameter\_prefix) | SSM Parameter Store prefix for non-secret backend runtime configuration. | `string` | n/a | yes |
| <a name="input_container_port"></a> [container\_port](#input\_container\_port) | Container port the backend listens on (and ALB target port). | `number` | `3000` | no |
| <a name="input_database_endpoint"></a> [database\_endpoint](#input\_database\_endpoint) | Database endpoint. | `string` | n/a | yes |
| <a name="input_database_password_secret_arn"></a> [database\_password\_secret\_arn](#input\_database\_password\_secret\_arn) | Secrets Manager secret ARN containing the RDS managed master user password JSON. | `string` | n/a | yes |
| <a name="input_database_url_secret_arn"></a> [database\_url\_secret\_arn](#input\_database\_url\_secret\_arn) | ARN of the IaC-composed DATABASE\_URL secret from app-config. | `string` | n/a | yes |
| <a name="input_desired_count"></a> [desired\_count](#input\_desired\_count) | Number of backend tasks. Always-on per decisions §9 (no scale-to-zero). | `number` | `1` | no |
| <a name="input_enable_execute_command"></a> [enable\_execute\_command](#input\_enable\_execute\_command) | Enable ECS Exec (SSM session) on the backend service. | `bool` | `false` | no |
| <a name="input_env"></a> [env](#input\_env) | Long environment name. | `string` | n/a | yes |
| <a name="input_env_slug"></a> [env\_slug](#input\_env\_slug) | Short environment slug used in AWS names. | `string` | n/a | yes |
| <a name="input_flyway_image_tag"></a> [flyway\_image\_tag](#input\_flyway\_image\_tag) | Immutable tag of the migration image in migrate\_repository\_url to run for this release's schema migration. | `string` | n/a | yes |
| <a name="input_health_check_grace_period_seconds"></a> [health\_check\_grace\_period\_seconds](#input\_health\_check\_grace\_period\_seconds) | Grace period before the ALB health check can fail a newly started task. | `number` | `60` | no |
| <a name="input_image_tag"></a> [image\_tag](#input\_image\_tag) | Container image tag deployed for the backend service. | `string` | n/a | yes |
| <a name="input_media_bucket_name"></a> [media\_bucket\_name](#input\_media\_bucket\_name) | S3 bucket name for media objects. | `string` | n/a | yes |
| <a name="input_migrate_repository_url"></a> [migrate\_repository\_url](#input\_migrate\_repository\_url) | ECR repository URL for the dedicated Flyway migration image (Flyway CLI + this release's SQL migration files). | `string` | n/a | yes |
| <a name="input_name_prefix"></a> [name\_prefix](#input\_name\_prefix) | Common readable name prefix: us-<env>-<region>. | `string` | n/a | yes |
| <a name="input_platform_admin_origin"></a> [platform\_admin\_origin](#input\_platform\_admin\_origin) | Origin of the platform admin SPA (e.g. https://platform.stg.unitsync.one). Derived from env.hcl, same as base\_domain — see decisions §7 Tier 2. | `string` | n/a | yes |
| <a name="input_project_name"></a> [project\_name](#input\_project\_name) | Human-readable project name used in tags. | `string` | n/a | yes |
| <a name="input_project_prefix"></a> [project\_prefix](#input\_project\_prefix) | Short project prefix used in AWS names. | `string` | n/a | yes |
| <a name="input_queue_arn"></a> [queue\_arn](#input\_queue\_arn) | WhatsApp outbound queue ARN for task IAM policies. | `string` | n/a | yes |
| <a name="input_queue_url"></a> [queue\_url](#input\_queue\_url) | WhatsApp outbound queue URL. | `string` | n/a | yes |
| <a name="input_redis_auth_token_secret_arn"></a> [redis\_auth\_token\_secret\_arn](#input\_redis\_auth\_token\_secret\_arn) | Secrets Manager secret ARN containing the Valkey/Redis auth token. | `string` | n/a | yes |
| <a name="input_redis_endpoint"></a> [redis\_endpoint](#input\_redis\_endpoint) | Redis endpoint. | `string` | n/a | yes |
| <a name="input_reports_bucket_name"></a> [reports\_bucket\_name](#input\_reports\_bucket\_name) | S3 bucket name for generated reports. | `string` | n/a | yes |
| <a name="input_repository_url"></a> [repository\_url](#input\_repository\_url) | ECR repository URL. | `string` | n/a | yes |
| <a name="input_runtime_secret_arn"></a> [runtime\_secret\_arn](#input\_runtime\_secret\_arn) | Concrete Secrets Manager secret ARN for backend runtime secrets. | `string` | n/a | yes |
| <a name="input_runtime_secret_name"></a> [runtime\_secret\_name](#input\_runtime\_secret\_name) | Secrets Manager secret name for backend runtime secrets. | `string` | n/a | yes |
| <a name="input_security_group_id"></a> [security\_group\_id](#input\_security\_group\_id) | Backend service security group ID. | `string` | n/a | yes |
| <a name="input_tags"></a> [tags](#input\_tags) | Additional tags applied to resources. | `map(string)` | `{}` | no |
| <a name="input_target_group_arn"></a> [target\_group\_arn](#input\_target\_group\_arn) | ALB target group ARN. | `string` | n/a | yes |
| <a name="input_task_cpu"></a> [task\_cpu](#input\_task\_cpu) | Fargate task CPU units for the backend task definition. | `string` | `"512"` | no |
| <a name="input_task_memory"></a> [task\_memory](#input\_task\_memory) | Fargate task memory (MiB) for the backend task definition. | `string` | `"1024"` | no |
| <a name="input_uploads_bucket_name"></a> [uploads\_bucket\_name](#input\_uploads\_bucket\_name) | S3 bucket name for bulk upload objects. | `string` | n/a | yes |
| <a name="input_vpc_id"></a> [vpc\_id](#input\_vpc\_id) | VPC ID. | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_assign_public_ip"></a> [assign\_public\_ip](#output\_assign\_public\_ip) | Whether Fargate tasks receive public IP addresses. |
| <a name="output_backend_log_group_arn"></a> [backend\_log\_group\_arn](#output\_backend\_log\_group\_arn) | CloudWatch log group ARN for the backend service. |
| <a name="output_backend_task_definition_arn"></a> [backend\_task\_definition\_arn](#output\_backend\_task\_definition\_arn) | Backend ECS task definition ARN. |
| <a name="output_backend_task_family"></a> [backend\_task\_family](#output\_backend\_task\_family) | Backend ECS task definition family. |
| <a name="output_cluster_arn"></a> [cluster\_arn](#output\_cluster\_arn) | ECS cluster ARN. |
| <a name="output_cluster_name"></a> [cluster\_name](#output\_cluster\_name) | ECS cluster name. |
| <a name="output_container_port"></a> [container\_port](#output\_container\_port) | Backend container and ALB target port. |
| <a name="output_execution_role_arn"></a> [execution\_role\_arn](#output\_execution\_role\_arn) | ECS task execution role ARN. |
| <a name="output_flyway_log_group_arn"></a> [flyway\_log\_group\_arn](#output\_flyway\_log\_group\_arn) | CloudWatch log group ARN for Flyway migrations. |
| <a name="output_flyway_task_definition_arn"></a> [flyway\_task\_definition\_arn](#output\_flyway\_task\_definition\_arn) | Flyway one-shot migration task definition ARN. |
| <a name="output_flyway_task_family"></a> [flyway\_task\_family](#output\_flyway\_task\_family) | Flyway ECS task definition family. |
| <a name="output_service_arn"></a> [service\_arn](#output\_service\_arn) | Backend ECS service ARN. |
| <a name="output_service_name"></a> [service\_name](#output\_service\_name) | ECS service name. |
| <a name="output_task_cpu"></a> [task\_cpu](#output\_task\_cpu) | Fargate CPU units used by backend and Flyway task definitions. |
| <a name="output_task_memory"></a> [task\_memory](#output\_task\_memory) | Fargate memory in MiB used by backend and Flyway task definitions. |
| <a name="output_task_role_arn"></a> [task\_role\_arn](#output\_task\_role\_arn) | ECS task (application) role ARN. |
<!-- END_TF_DOCS -->