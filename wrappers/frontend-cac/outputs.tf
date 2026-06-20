output "bucket_name" {
  description = "CAC SPA bucket name."
  value       = module.cac_spa.bucket_name
}

output "cloudfront_domain_name" {
  description = "CAC CloudFront domain name."
  value       = module.cac_spa.cloudfront_domain_name
}

output "dns_target" {
  description = "DNS target that the shared-account DNS stack should publish."
  value = {
    record_name = var.cac_domain_name
    target      = module.cac_spa.cloudfront_domain_name
    routing     = "wildcard-tenant"
  }
}
