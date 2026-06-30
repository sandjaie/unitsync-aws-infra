output "redis_endpoint" {
  description = "Redis endpoint."
  value       = module.redis.endpoint
}

output "redis_port" {
  description = "Redis port."
  value       = module.redis.port
}

output "redis_auth_token_secret_arn" {
  description = "Secrets Manager secret ARN containing the Valkey auth token."
  value       = module.redis.auth_token_secret_arn
}
