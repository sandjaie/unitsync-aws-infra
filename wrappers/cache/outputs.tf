output "redis_endpoint" {
  description = "Redis endpoint."
  value       = module.redis.endpoint
}

output "redis_port" {
  description = "Redis port."
  value       = module.redis.port
}
