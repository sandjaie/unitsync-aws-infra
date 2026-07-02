output "role_name" {
  description = "IAM role name for GitHub Actions."
  value       = module.github_oidc_role.role_name
}

output "role_arn" {
  description = "IAM role ARN for GitHub Actions."
  value       = module.github_oidc_role.role_arn
}

output "github_oidc_provider_arn" {
  description = "IAM OIDC provider ARN for GitHub Actions."
  value       = module.github_oidc_role.github_oidc_provider_arn
}
