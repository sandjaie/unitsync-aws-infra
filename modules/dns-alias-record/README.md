<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_alias_dns_name"></a> [alias\_dns\_name](#input\_alias\_dns\_name) | Alias target DNS name (ALB or CloudFront domain name). | `string` | n/a | yes |
| <a name="input_alias_zone_id"></a> [alias\_zone\_id](#input\_alias\_zone\_id) | Route 53 hosted zone ID for the alias target. | `string` | n/a | yes |
| <a name="input_allow_overwrite"></a> [allow\_overwrite](#input\_allow\_overwrite) | Allow replacing an existing record with the same name and type (for example cutover bridge A records). | `bool` | `true` | no |
| <a name="input_evaluate_target_health"></a> [evaluate\_target\_health](#input\_evaluate\_target\_health) | Whether Route 53 should evaluate target health for the alias. | `bool` | `true` | no |
| <a name="input_hosted_zone_id"></a> [hosted\_zone\_id](#input\_hosted\_zone\_id) | Route 53 hosted zone ID that owns the record. | `string` | n/a | yes |
| <a name="input_record_name"></a> [record\_name](#input\_record\_name) | DNS name to publish (for example api.stg.unitsync.one). | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_record_fqdn"></a> [record\_fqdn](#output\_record\_fqdn) | Fully qualified DNS name for the alias record. |
| <a name="output_record_name"></a> [record\_name](#output\_record\_name) | Published DNS record name. |
<!-- END_TF_DOCS -->