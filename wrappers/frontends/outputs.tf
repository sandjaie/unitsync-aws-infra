output "cac_bucket_name" {
  description = "CAC SPA bucket name."
  value       = module.cac_spa.bucket_name
}

output "admin_bucket_name" {
  description = "Platform admin SPA bucket name."
  value       = module.admin_spa.bucket_name
}

output "cac_cloudfront_domain_name" {
  description = "CAC CloudFront domain name."
  value       = module.cac_spa.cloudfront_domain_name
}

output "admin_cloudfront_domain_name" {
  description = "Platform admin CloudFront domain name."
  value       = module.admin_spa.cloudfront_domain_name
}

