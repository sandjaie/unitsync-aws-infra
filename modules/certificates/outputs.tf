output "api_certificate_arn" {
  description = "ACM certificate ARN for the API ALB listener."
  value       = null
}

output "cac_certificate_arn" {
  description = "ACM certificate ARN in us-east-1 for the CAC CloudFront distribution."
  value       = null
}

output "admin_certificate_arn" {
  description = "ACM certificate ARN in us-east-1 for the Platform Admin CloudFront distribution."
  value       = null
}

output "docs_certificate_arn" {
  description = "ACM certificate ARN in us-east-1 for the docs CloudFront distribution."
  value       = null
}
