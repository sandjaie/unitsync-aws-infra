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
| <a name="input_tags"></a> [tags](#input\_tags) | Additional tags applied to resources. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_media_bucket_arn"></a> [media\_bucket\_arn](#output\_media\_bucket\_arn) | S3 bucket ARN for media objects. |
| <a name="output_media_bucket_name"></a> [media\_bucket\_name](#output\_media\_bucket\_name) | S3 bucket name for media objects. |
| <a name="output_reports_bucket_arn"></a> [reports\_bucket\_arn](#output\_reports\_bucket\_arn) | S3 bucket ARN for generated reports. |
| <a name="output_reports_bucket_name"></a> [reports\_bucket\_name](#output\_reports\_bucket\_name) | S3 bucket name for generated reports. |
| <a name="output_uploads_bucket_arn"></a> [uploads\_bucket\_arn](#output\_uploads\_bucket\_arn) | S3 bucket ARN for bulk upload objects. |
| <a name="output_uploads_bucket_name"></a> [uploads\_bucket\_name](#output\_uploads\_bucket\_name) | S3 bucket name for bulk upload objects. |
<!-- END_TF_DOCS -->