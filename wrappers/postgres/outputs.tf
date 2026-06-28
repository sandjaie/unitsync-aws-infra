output "database_endpoint" {
  description = "Postgres endpoint."
  value       = module.rds.endpoint
}

output "database_port" {
  description = "Postgres port."
  value       = module.rds.port
}

output "database_password_secret_arn" {
  description = "Secrets Manager secret ARN for the RDS managed master user password."
  value       = module.rds.master_user_secret_arn
}
