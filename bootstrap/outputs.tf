output "state_bucket_name" {
  description = "S3 state bucket name."
  value       = aws_s3_bucket.state.bucket
}

output "ci_plan_role_arn" {
  description = "IAM role ARN for GitHub Actions plan-only CI."
  value       = aws_iam_role.ci_plan.arn
}

output "state_kms_key_arn" {
  description = "KMS key ARN used by the state bucket."
  value       = var.enable_state_kms ? aws_kms_key.state[0].arn : null
}

output "account_id" {
  description = "AWS account ID bootstrapped by this stack."
  value       = data.aws_caller_identity.current.account_id
}
