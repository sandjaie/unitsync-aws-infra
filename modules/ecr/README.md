<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_aws_region"></a> [aws\_region](#input\_aws\_region) | AWS region for this environment. | `string` | n/a | yes |
| <a name="input_env"></a> [env](#input\_env) | Long environment name. | `string` | n/a | yes |
| <a name="input_env_slug"></a> [env\_slug](#input\_env\_slug) | Short environment slug used in AWS names. | `string` | n/a | yes |
| <a name="input_name_prefix"></a> [name\_prefix](#input\_name\_prefix) | Common readable name prefix: us-<env>-<region>. | `string` | n/a | yes |
| <a name="input_project_name"></a> [project\_name](#input\_project\_name) | Human-readable project name used in tags. | `string` | n/a | yes |
| <a name="input_project_prefix"></a> [project\_prefix](#input\_project\_prefix) | Short project prefix used in AWS names. | `string` | n/a | yes |
| <a name="input_pull_account_ids"></a> [pull\_account\_ids](#input\_pull\_account\_ids) | AWS account IDs allowed to pull and push images from/to this ECR repository (ECS pull + CI push). | `list(string)` | `[]` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Additional tags applied to resources. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_migrate_repository_arn"></a> [migrate\_repository\_arn](#output\_migrate\_repository\_arn) | Flyway migration ECR repository ARN. |
| <a name="output_migrate_repository_url"></a> [migrate\_repository\_url](#output\_migrate\_repository\_url) | Flyway migration ECR repository URL. |
| <a name="output_repository_arn"></a> [repository\_arn](#output\_repository\_arn) | Backend ECR repository ARN. |
| <a name="output_repository_url"></a> [repository\_url](#output\_repository\_url) | Backend ECR repository URL. |
<!-- END_TF_DOCS -->