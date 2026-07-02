output "runtime_secret_name" {
  description = "Secrets Manager secret name for backend runtime secrets."
  value       = local.runtime_secret_name
}

output "runtime_secret_full_name" {
  description = "Readable full name tag for the backend runtime secret."
  value       = local.runtime_secret_full_name
}

output "runtime_secret_keys" {
  description = "Backend environment variable keys stored in the runtime secret."
  value       = local.runtime_secret_keys
}

output "non_rotating_secret_keys" {
  description = "Secret keys that must not be rotated without an application migration."
  value       = local.non_rotating_secret_keys
}

output "config_parameter_prefix" {
  description = "SSM Parameter Store prefix for non-secret backend runtime configuration."
  value       = local.config_parameter_prefix
}

output "config_parameter_names" {
  description = "SSM Parameter Store names for non-secret backend runtime configuration."
  value       = local.config_parameter_names
}

output "parameter_prefix" {
  description = "Deprecated alias for config_parameter_prefix."
  value       = local.config_parameter_prefix
}

output "runtime_secret_arn" {
  description = "ARN of the backend runtime Secrets Manager secret."
  value       = aws_secretsmanager_secret.runtime.arn
}

output "database_url_secret_arn" {
  description = "ARN of the IaC-composed DATABASE_URL secret. Null when postgres outputs are not wired."
  value       = local.compose_database_url ? aws_secretsmanager_secret.database_url[0].arn : null
}

output "database_url_secret_name" {
  description = "Secrets Manager name for the IaC-composed DATABASE_URL secret."
  value       = local.compose_database_url ? local.database_url_secret_name : null
}
