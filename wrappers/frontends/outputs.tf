output "cac_bucket_name" {
  description = "CAC SPA bucket name."
  value       = module.cac_spa.bucket_name
}

output "admin_bucket_name" {
  description = "Platform admin SPA bucket name."
  value       = module.admin_spa.bucket_name
}

output "docs_bucket_name" {
  description = "Docs site bucket name."
  value       = module.docs_site.bucket_name
}

output "cac_cloudfront_domain_name" {
  description = "CAC CloudFront domain name."
  value       = module.cac_spa.cloudfront_domain_name
}

output "admin_cloudfront_domain_name" {
  description = "Platform admin CloudFront domain name."
  value       = module.admin_spa.cloudfront_domain_name
}

output "docs_cloudfront_domain_name" {
  description = "Docs site CloudFront domain name."
  value       = module.docs_site.cloudfront_domain_name
}

output "frontend_dns_targets" {
  description = "DNS targets that the shared-account DNS stack should publish."
  value = {
    cac = {
      record_name = var.cac_domain_name
      target      = module.cac_spa.cloudfront_domain_name
      routing     = "wildcard-tenant"
    }
    admin = {
      record_name = var.admin_domain_name
      target      = module.admin_spa.cloudfront_domain_name
    }
    docs = {
      record_name = var.docs_domain_name
      target      = module.docs_site.cloudfront_domain_name
    }
  }
}
