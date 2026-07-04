output "bucket_name" {
  description = "Docs site bucket name."
  value       = module.docs_site.bucket_name
}

output "cloudfront_domain_name" {
  description = "Docs site CloudFront domain name."
  value       = module.docs_site.cloudfront_domain_name
}

output "cloudfront_hosted_zone_id" {
  description = "Docs site CloudFront hosted zone ID for Route 53 alias records."
  value       = module.docs_site.cloudfront_hosted_zone_id
}

output "distribution_id" {
  description = "Docs site CloudFront distribution ID."
  value       = module.docs_site.distribution_id
}

output "distribution_arn" {
  description = "Docs site CloudFront distribution ARN."
  value       = module.docs_site.distribution_arn
}

output "dns_target" {
  description = "Docs site DNS alias published (or intended) in the shared hosted zone."
  value = {
    record_name = var.docs_domain_name
    target      = module.docs_site.cloudfront_domain_name
    zone_id     = module.docs_site.cloudfront_hosted_zone_id
    fqdn        = try(module.docs_dns_record[0].record_fqdn, null)
  }
}
