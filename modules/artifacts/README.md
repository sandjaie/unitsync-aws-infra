<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_aws_region"></a> [aws\_region](#input\_aws\_region) | AWS region for this environment. | `string` | n/a | yes |
| <a name="input_build_account_ids"></a> [build\_account\_ids](#input\_build\_account\_ids) | AWS account IDs allowed to write frontend build artifacts (s3:PutObject on frontend/* only). Deploy accounts must not be listed here. | `list(string)` | `[]` | no |
| <a name="input_deploy_account_ids"></a> [deploy\_account\_ids](#input\_deploy\_account\_ids) | AWS account IDs allowed to read frontend build artifacts (s3:GetObject + prefix-scoped s3:ListBucket). Never grant s3:PutObject to these accounts. | `list(string)` | `[]` | no |
| <a name="input_env"></a> [env](#input\_env) | Long environment name. | `string` | n/a | yes |
| <a name="input_env_slug"></a> [env\_slug](#input\_env\_slug) | Short environment slug used in AWS names. | `string` | n/a | yes |
| <a name="input_frontend_artifact_expiration_days"></a> [frontend\_artifact\_expiration\_days](#input\_frontend\_artifact\_expiration\_days) | Days after which objects under frontend/ expire. Write-once keys; lifecycle is a flat blanket expiry until rollback retention is refined. | `number` | `90` | no |
| <a name="input_name_prefix"></a> [name\_prefix](#input\_name\_prefix) | Common readable name prefix: us-<env>-<region>. | `string` | n/a | yes |
| <a name="input_project_name"></a> [project\_name](#input\_project\_name) | Human-readable project name used in tags. | `string` | n/a | yes |
| <a name="input_project_prefix"></a> [project\_prefix](#input\_project\_prefix) | Short project prefix used in AWS names. | `string` | n/a | yes |
| <a name="input_tags"></a> [tags](#input\_tags) | Additional tags applied to resources. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_bucket_arn"></a> [bucket\_arn](#output\_bucket\_arn) | Shared frontend artifacts S3 bucket ARN. |
| <a name="output_bucket_name"></a> [bucket\_name](#output\_bucket\_name) | Shared frontend artifacts S3 bucket name. |
| <a name="output_frontend_object_arn_prefix"></a> [frontend\_object\_arn\_prefix](#output\_frontend\_object\_arn\_prefix) | ARN prefix for objects under frontend/ (for IAM policy Resource lists). |
<!-- END_TF_DOCS -->