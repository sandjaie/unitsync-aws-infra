output "bucket_name" {
  description = "Docs site bucket name."
  value       = module.docs_site.bucket_name
}

output "cloudfront_domain_name" {
  description = "Docs site CloudFront domain name."
  value       = module.docs_site.cloudfront_domain_name
}

output "dns_target" {
  description = "DNS target that the shared-account DNS stack should publish."
  value = {
    record_name = var.docs_domain_name
    target      = module.docs_site.cloudfront_domain_name
  }
}
