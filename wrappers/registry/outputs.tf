output "repository_url" {
  description = "Backend ECR repository URL."
  value       = module.ecr.repository_url
}

output "migrate_repository_url" {
  description = "Flyway migration ECR repository URL."
  value       = module.ecr.migrate_repository_url
}
