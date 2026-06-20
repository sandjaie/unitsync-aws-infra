output "bucket_name" {
  description = "Platform admin SPA bucket name."
  value       = module.admin_spa.bucket_name
}

output "cloudfront_domain_name" {
  description = "Platform admin CloudFront domain name."
  value       = module.admin_spa.cloudfront_domain_name
}

output "dns_target" {
  description = "DNS target that the shared-account DNS stack should publish."
  value = {
    record_name = var.admin_domain_name
    target      = module.admin_spa.cloudfront_domain_name
  }
}
