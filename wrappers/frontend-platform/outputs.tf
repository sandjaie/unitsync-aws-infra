output "bucket_name" {
  description = "Platform admin SPA bucket name."
  value       = module.admin_spa.bucket_name
}

output "cloudfront_domain_name" {
  description = "Platform admin CloudFront domain name."
  value       = module.admin_spa.cloudfront_domain_name
}

output "cloudfront_hosted_zone_id" {
  description = "Platform admin CloudFront hosted zone ID for Route 53 alias records."
  value       = module.admin_spa.cloudfront_hosted_zone_id
}

output "distribution_id" {
  description = "Platform admin CloudFront distribution ID."
  value       = module.admin_spa.distribution_id
}

output "distribution_arn" {
  description = "Platform admin CloudFront distribution ARN."
  value       = module.admin_spa.distribution_arn
}

output "dns_target" {
  description = "DNS target that the shared-account DNS stack should publish."
  value = {
    record_name = var.admin_domain_name
    target      = module.admin_spa.cloudfront_domain_name
    zone_id     = module.admin_spa.cloudfront_hosted_zone_id
  }
}
