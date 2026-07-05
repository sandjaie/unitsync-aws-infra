<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_comment"></a> [comment](#input\_comment) | Comment for the Route 53 hosted zone. | `string` | `"Managed by OpenTofu."` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Additional tags applied to the hosted zone. | `map(string)` | `{}` | no |
| <a name="input_zone_name"></a> [zone\_name](#input\_zone\_name) | Public Route 53 hosted zone name. | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_arn"></a> [arn](#output\_arn) | Route 53 hosted zone ARN. |
| <a name="output_name"></a> [name](#output\_name) | Route 53 hosted zone name. |
| <a name="output_name_servers"></a> [name\_servers](#output\_name\_servers) | Route 53 hosted zone name servers. |
| <a name="output_zone_id"></a> [zone\_id](#output\_zone\_id) | Route 53 hosted zone ID. |
<!-- END_TF_DOCS -->