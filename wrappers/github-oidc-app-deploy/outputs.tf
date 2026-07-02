output "role_name" {
  description = "IAM role name for application GitHub Actions deploys."
  value       = module.github_oidc_app_deploy.role_name
}

output "role_arn" {
  description = "IAM role ARN for application GitHub Actions deploys."
  value       = module.github_oidc_app_deploy.role_arn
}
