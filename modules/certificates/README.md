<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_admin_domain_name"></a> [admin\_domain\_name](#input\_admin\_domain\_name) | Platform Admin frontend DNS name. | `string` | n/a | yes |
| <a name="input_alb_certificate_region"></a> [alb\_certificate\_region](#input\_alb\_certificate\_region) | Region where the ALB certificate is created. | `string` | n/a | yes |
| <a name="input_api_domain_name"></a> [api\_domain\_name](#input\_api\_domain\_name) | API DNS name. | `string` | n/a | yes |
| <a name="input_aws_region"></a> [aws\_region](#input\_aws\_region) | AWS region for this environment. | `string` | n/a | yes |
| <a name="input_cac_domain_name"></a> [cac\_domain\_name](#input\_cac\_domain\_name) | Wildcard CAC tenant DNS name. | `string` | n/a | yes |
| <a name="input_cloudfront_certificate_region"></a> [cloudfront\_certificate\_region](#input\_cloudfront\_certificate\_region) | Region where CloudFront certificates are created. Must be us-east-1. | `string` | n/a | yes |
| <a name="input_docs_domain_name"></a> [docs\_domain\_name](#input\_docs\_domain\_name) | Docs site DNS name. | `string` | n/a | yes |
| <a name="input_env"></a> [env](#input\_env) | Long environment name. | `string` | n/a | yes |
| <a name="input_env_slug"></a> [env\_slug](#input\_env\_slug) | Short environment slug used in AWS names. | `string` | n/a | yes |
| <a name="input_name_prefix"></a> [name\_prefix](#input\_name\_prefix) | Common readable name prefix: us-<env>-<region>. | `string` | n/a | yes |
| <a name="input_project_name"></a> [project\_name](#input\_project\_name) | Human-readable project name used in tags. | `string` | n/a | yes |
| <a name="input_project_prefix"></a> [project\_prefix](#input\_project\_prefix) | Short project prefix used in AWS names. | `string` | n/a | yes |
| <a name="input_tags"></a> [tags](#input\_tags) | Additional tags applied to resources. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_admin_certificate_arn"></a> [admin\_certificate\_arn](#output\_admin\_certificate\_arn) | ACM certificate ARN in us-east-1 for the Platform Admin CloudFront distribution. |
| <a name="output_api_certificate_arn"></a> [api\_certificate\_arn](#output\_api\_certificate\_arn) | ACM certificate ARN for the API ALB listener. |
| <a name="output_cac_certificate_arn"></a> [cac\_certificate\_arn](#output\_cac\_certificate\_arn) | ACM certificate ARN in us-east-1 for the CAC CloudFront distribution. |
| <a name="output_certificate_validation_options"></a> [certificate\_validation\_options](#output\_certificate\_validation\_options) | DNS validation records (domain\_name, resource\_record\_name/type/value) for each certificate, to be published in the shared hosted zone. |
| <a name="output_docs_certificate_arn"></a> [docs\_certificate\_arn](#output\_docs\_certificate\_arn) | ACM certificate ARN in us-east-1 for the docs CloudFront distribution. |
<!-- END_TF_DOCS -->