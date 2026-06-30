output "repository_url" {
  description = "Backend ECR repository URL."
  value       = aws_ecr_repository.this["backend-api"].repository_url
}

output "repository_arn" {
  description = "Backend ECR repository ARN."
  value       = aws_ecr_repository.this["backend-api"].arn
}

output "migrate_repository_url" {
  description = "Flyway migration ECR repository URL."
  value       = aws_ecr_repository.this["migrate"].repository_url
}

output "migrate_repository_arn" {
  description = "Flyway migration ECR repository ARN."
  value       = aws_ecr_repository.this["migrate"].arn
}
