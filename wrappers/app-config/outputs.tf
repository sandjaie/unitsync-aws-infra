output "runtime_secret_name" {
  description = "Secrets Manager secret name for backend runtime secrets."
  value       = module.secrets.runtime_secret_name
}

output "runtime_secret_full_name" {
  description = "Readable full name tag for the backend runtime secret."
  value       = module.secrets.runtime_secret_full_name
}

output "runtime_secret_keys" {
  description = "Backend environment variable keys stored in the runtime secret."
  value       = module.secrets.runtime_secret_keys
}

output "non_rotating_secret_keys" {
  description = "Secret keys that must not be rotated without an application migration."
  value       = module.secrets.non_rotating_secret_keys
}

output "config_parameter_prefix" {
  description = "SSM Parameter Store prefix for non-secret backend runtime configuration."
  value       = module.secrets.config_parameter_prefix
}

output "config_parameter_names" {
  description = "SSM Parameter Store names for non-secret backend runtime configuration."
  value       = module.secrets.config_parameter_names
}

output "parameter_prefix" {
  description = "Deprecated alias for config_parameter_prefix."
  value       = module.secrets.parameter_prefix
}

output "runtime_secret_arn" {
  description = "ARN of the backend runtime Secrets Manager secret."
  value       = module.secrets.runtime_secret_arn
}

output "database_url_secret_arn" {
  description = "ARN of the IaC-composed DATABASE_URL secret."
  value       = module.secrets.database_url_secret_arn
}

output "database_url_secret_name" {
  description = "Secrets Manager name for the IaC-composed DATABASE_URL secret."
  value       = module.secrets.database_url_secret_name
}
