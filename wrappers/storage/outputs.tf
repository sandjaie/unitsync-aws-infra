output "media_bucket_name" {
  description = "S3 bucket name for media objects."
  value       = module.storage.media_bucket_name
}

output "uploads_bucket_name" {
  description = "S3 bucket name for bulk upload objects."
  value       = module.storage.uploads_bucket_name
}

output "reports_bucket_name" {
  description = "S3 bucket name for generated reports."
  value       = module.storage.reports_bucket_name
}
