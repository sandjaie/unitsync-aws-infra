output "role_name" {
  description = "IAM role name for application GitHub Actions deploys."
  value       = aws_iam_role.this.name
}

output "role_arn" {
  description = "IAM role ARN for application GitHub Actions deploys."
  value       = aws_iam_role.this.arn
}
