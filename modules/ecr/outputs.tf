output "repository_url" {
  description = "Backend ECR repository URL."
  value       = aws_ecr_repository.this.repository_url
}

output "repository_arn" {
  description = "Backend ECR repository ARN."
  value       = aws_ecr_repository.this.arn
}
