<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_api_public_base_url"></a> [api\_public\_base\_url](#input\_api\_public\_base\_url) | Deprecated: was used for SSM seeding; URLs are now Tier 2 generated env in backend-service. | `string` | `""` | no |
| <a name="input_aws_region"></a> [aws\_region](#input\_aws\_region) | AWS region for this environment. | `string` | n/a | yes |
| <a name="input_base_domain"></a> [base\_domain](#input\_base\_domain) | Base domain for this environment (e.g. stg.unitsync.one). | `string` | n/a | yes |
| <a name="input_database_endpoint"></a> [database\_endpoint](#input\_database\_endpoint) | Postgres endpoint from the postgres stack. With database\_password\_secret\_arn, IaC composes DATABASE\_URL into a dedicated secret. | `string` | `""` | no |
| <a name="input_database_name"></a> [database\_name](#input\_database\_name) | Postgres database name. | `string` | `"unitsync"` | no |
| <a name="input_database_password_secret_arn"></a> [database\_password\_secret\_arn](#input\_database\_password\_secret\_arn) | Secrets Manager ARN for the RDS managed master user password JSON from the postgres stack. | `string` | `""` | no |
| <a name="input_database_port"></a> [database\_port](#input\_database\_port) | Postgres port. | `number` | `5432` | no |
| <a name="input_database_username"></a> [database\_username](#input\_database\_username) | Postgres application user. | `string` | `"app"` | no |
| <a name="input_email_provider_key_name"></a> [email\_provider\_key\_name](#input\_email\_provider\_key\_name) | Exact runtime secret key name for the email-provider API key. Must be supplied by core before enabling (do not guess). | `string` | `""` | no |
| <a name="input_enable_email_provider_key"></a> [enable\_email\_provider\_key](#input\_enable\_email\_provider\_key) | Provision the email-provider API key runtime secret. Requires email\_provider\_key\_name. | `bool` | `false` | no |
| <a name="input_enable_expo"></a> [enable\_expo](#input\_enable\_expo) | Provision the EXPO\_ACCESS\_TOKEN runtime secret key. Likely first to flip on for unitsync-guard-android in staging. | `bool` | `false` | no |
| <a name="input_enable_sentry"></a> [enable\_sentry](#input\_enable\_sentry) | Provision the SENTRY\_BACKEND\_DSN runtime secret key. Off until Sentry is wired up. | `bool` | `false` | no |
| <a name="input_enable_sms"></a> [enable\_sms](#input\_enable\_sms) | Provision the MSG91\_AUTH\_KEY runtime secret key. Off in staging until SMS fallback is enabled. | `bool` | `false` | no |
| <a name="input_enable_voice_ivr"></a> [enable\_voice\_ivr](#input\_enable\_voice\_ivr) | Provision Voice IVR runtime secret keys (VOICE\_IVR\_*). Off in staging until the provider is enabled. | `bool` | `false` | no |
| <a name="input_enable_whatsapp_registration"></a> [enable\_whatsapp\_registration](#input\_enable\_whatsapp\_registration) | Provision the WHATSAPP\_REGISTRATION\_PIN runtime secret key. Only needed while registering the WhatsApp number. | `bool` | `false` | no |
| <a name="input_env"></a> [env](#input\_env) | Long environment name. | `string` | n/a | yes |
| <a name="input_env_slug"></a> [env\_slug](#input\_env\_slug) | Short environment slug used in AWS names. | `string` | n/a | yes |
| <a name="input_name_prefix"></a> [name\_prefix](#input\_name\_prefix) | Common readable name prefix: us-<env>-<region>. | `string` | n/a | yes |
| <a name="input_platform_admin_origin"></a> [platform\_admin\_origin](#input\_platform\_admin\_origin) | Deprecated: was used for SSM seeding; URLs are now Tier 2 generated env in backend-service. | `string` | `""` | no |
| <a name="input_project_name"></a> [project\_name](#input\_project\_name) | Human-readable project name used in tags. | `string` | n/a | yes |
| <a name="input_project_prefix"></a> [project\_prefix](#input\_project\_prefix) | Short project prefix used in AWS names. | `string` | n/a | yes |
| <a name="input_tags"></a> [tags](#input\_tags) | Additional tags applied to resources. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_config_parameter_names"></a> [config\_parameter\_names](#output\_config\_parameter\_names) | SSM Parameter Store names for non-secret backend runtime configuration. |
| <a name="output_config_parameter_prefix"></a> [config\_parameter\_prefix](#output\_config\_parameter\_prefix) | SSM Parameter Store prefix for non-secret backend runtime configuration. |
| <a name="output_database_url_secret_arn"></a> [database\_url\_secret\_arn](#output\_database\_url\_secret\_arn) | ARN of the IaC-composed DATABASE\_URL secret. Null when postgres outputs are not wired. |
| <a name="output_database_url_secret_name"></a> [database\_url\_secret\_name](#output\_database\_url\_secret\_name) | Secrets Manager name for the IaC-composed DATABASE\_URL secret. |
| <a name="output_non_rotating_secret_keys"></a> [non\_rotating\_secret\_keys](#output\_non\_rotating\_secret\_keys) | Secret keys that must not be rotated without an application migration. |
| <a name="output_parameter_prefix"></a> [parameter\_prefix](#output\_parameter\_prefix) | Deprecated alias for config\_parameter\_prefix. |
| <a name="output_runtime_secret_arn"></a> [runtime\_secret\_arn](#output\_runtime\_secret\_arn) | ARN of the backend runtime Secrets Manager secret. |
| <a name="output_runtime_secret_full_name"></a> [runtime\_secret\_full\_name](#output\_runtime\_secret\_full\_name) | Readable full name tag for the backend runtime secret. |
| <a name="output_runtime_secret_keys"></a> [runtime\_secret\_keys](#output\_runtime\_secret\_keys) | Backend environment variable keys stored in the runtime secret. |
| <a name="output_runtime_secret_name"></a> [runtime\_secret\_name](#output\_runtime\_secret\_name) | Secrets Manager secret name for backend runtime secrets. |
<!-- END_TF_DOCS -->