output "database_endpoint" {
  description = "Postgres endpoint."
  value       = module.rds.endpoint
}

output "database_port" {
  description = "Postgres port."
  value       = module.rds.port
}

output "redis_endpoint" {
  description = "Redis endpoint."
  value       = module.redis.endpoint
}

output "redis_port" {
  description = "Redis port."
  value       = module.redis.port
}

