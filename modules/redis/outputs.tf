output "endpoint" {
  description = "Redis endpoint."
  value       = aws_elasticache_replication_group.this.primary_endpoint_address
}

output "port" {
  description = "Redis port."
  value       = 6379
}

output "auth_token_secret_arn" {
  description = "Secrets Manager secret ARN containing the Valkey auth token."
  value       = aws_secretsmanager_secret.auth_token.arn
}
