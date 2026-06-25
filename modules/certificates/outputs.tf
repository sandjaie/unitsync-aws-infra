output "api_certificate_arn" {
  description = "ACM certificate ARN for the API ALB listener."
  value       = aws_acm_certificate.api.arn
}

output "cac_certificate_arn" {
  description = "ACM certificate ARN in us-east-1 for the CAC CloudFront distribution."
  value       = aws_acm_certificate.cac.arn
}

output "admin_certificate_arn" {
  description = "ACM certificate ARN in us-east-1 for the Platform Admin CloudFront distribution."
  value       = aws_acm_certificate.admin.arn
}

output "docs_certificate_arn" {
  description = "ACM certificate ARN in us-east-1 for the docs CloudFront distribution."
  value       = aws_acm_certificate.docs.arn
}

# DNS validation records for all four certificates. The shared account that owns
# the hosted zone publishes these CNAME records to complete ACM DNS validation.
# Keyed by certificate so the shared-account DNS process can publish each one.
output "certificate_validation_options" {
  description = "DNS validation records (domain_name, resource_record_name/type/value) for each certificate, to be published in the shared hosted zone."
  value = {
    for key, cert in {
      api   = aws_acm_certificate.api
      cac   = aws_acm_certificate.cac
      admin = aws_acm_certificate.admin
      docs  = aws_acm_certificate.docs
      } : key => [
      for opt in cert.domain_validation_options : {
        domain_name           = opt.domain_name
        resource_record_name  = opt.resource_record_name
        resource_record_type  = opt.resource_record_type
        resource_record_value = opt.resource_record_value
      }
    ]
  }
}
