<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_admin_cf_domain"></a> [admin\_cf\_domain](#input\_admin\_cf\_domain) | Platform admin CloudFront domain name. | `string` | n/a | yes |
| <a name="input_admin_domain_name"></a> [admin\_domain\_name](#input\_admin\_domain\_name) | Platform admin frontend DNS name. | `string` | n/a | yes |
| <a name="input_alb_dns_name"></a> [alb\_dns\_name](#input\_alb\_dns\_name) | ALB DNS name. | `string` | n/a | yes |
| <a name="input_alb_zone_id"></a> [alb\_zone\_id](#input\_alb\_zone\_id) | ALB Route 53 zone ID. | `string` | n/a | yes |
| <a name="input_api_domain_name"></a> [api\_domain\_name](#input\_api\_domain\_name) | API DNS name. | `string` | n/a | yes |
| <a name="input_aws_region"></a> [aws\_region](#input\_aws\_region) | AWS region for this environment. | `string` | n/a | yes |
| <a name="input_cac_cf_domain"></a> [cac\_cf\_domain](#input\_cac\_cf\_domain) | CAC CloudFront domain name. | `string` | n/a | yes |
| <a name="input_cac_domain_name"></a> [cac\_domain\_name](#input\_cac\_domain\_name) | Wildcard CAC tenant DNS name. | `string` | n/a | yes |
| <a name="input_docs_cf_domain"></a> [docs\_cf\_domain](#input\_docs\_cf\_domain) | Docs site CloudFront domain name. | `string` | n/a | yes |
| <a name="input_docs_domain_name"></a> [docs\_domain\_name](#input\_docs\_domain\_name) | Docs site DNS name. | `string` | n/a | yes |
| <a name="input_domain_name"></a> [domain\_name](#input\_domain\_name) | Base hosted zone name. | `string` | n/a | yes |
| <a name="input_env"></a> [env](#input\_env) | Long environment name. | `string` | n/a | yes |
| <a name="input_env_slug"></a> [env\_slug](#input\_env\_slug) | Short environment slug used in AWS names. | `string` | n/a | yes |
| <a name="input_name_prefix"></a> [name\_prefix](#input\_name\_prefix) | Common readable name prefix: us-<env>-<region>. | `string` | n/a | yes |
| <a name="input_project_name"></a> [project\_name](#input\_project\_name) | Human-readable project name used in tags. | `string` | n/a | yes |
| <a name="input_project_prefix"></a> [project\_prefix](#input\_project\_prefix) | Short project prefix used in AWS names. | `string` | n/a | yes |
| <a name="input_tags"></a> [tags](#input\_tags) | Additional tags applied to resources. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_managed_records"></a> [managed\_records](#output\_managed\_records) | DNS records managed by this module. |
<!-- END_TF_DOCS -->