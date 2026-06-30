output "api_certificate_arn" {
  description = "ACM certificate ARN for the API ALB listener."
  value       = module.certificates.api_certificate_arn
}

output "cac_certificate_arn" {
  description = "ACM certificate ARN in us-east-1 for the CAC CloudFront distribution."
  value       = module.certificates.cac_certificate_arn
}

output "admin_certificate_arn" {
  description = "ACM certificate ARN in us-east-1 for the Platform Admin CloudFront distribution."
  value       = module.certificates.admin_certificate_arn
}

output "docs_certificate_arn" {
  description = "ACM certificate ARN in us-east-1 for the docs CloudFront distribution."
  value       = module.certificates.docs_certificate_arn
}

output "certificate_validation_options" {
  description = "DNS validation records for each certificate, to be published in the shared hosted zone."
  value       = module.certificates.certificate_validation_options
}
