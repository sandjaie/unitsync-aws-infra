output "database_endpoint" {
  description = "Postgres endpoint."
  value       = module.rds.endpoint
}

output "database_port" {
  description = "Postgres port."
  value       = module.rds.port
}
