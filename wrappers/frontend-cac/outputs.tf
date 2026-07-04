output "bucket_name" {
  description = "CAC SPA bucket name."
  value       = module.cac_spa.bucket_name
}

output "cloudfront_domain_name" {
  description = "CAC CloudFront domain name."
  value       = module.cac_spa.cloudfront_domain_name
}

output "cloudfront_hosted_zone_id" {
  description = "CAC CloudFront hosted zone ID for Route 53 alias records."
  value       = module.cac_spa.cloudfront_hosted_zone_id
}

output "distribution_id" {
  description = "CAC CloudFront distribution ID."
  value       = module.cac_spa.distribution_id
}

output "distribution_arn" {
  description = "CAC CloudFront distribution ARN."
  value       = module.cac_spa.distribution_arn
}

output "dns_target" {
  description = "CAC DNS alias published (or intended) in the shared hosted zone."
  value = {
    record_name = var.cac_domain_name
    target      = module.cac_spa.cloudfront_domain_name
    zone_id     = module.cac_spa.cloudfront_hosted_zone_id
    routing     = "wildcard-tenant"
    fqdn        = try(module.cac_dns_record[0].record_fqdn, null)
  }
}
