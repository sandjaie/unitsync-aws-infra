output "media_bucket_name" {
  description = "S3 bucket name for media objects."
  value       = local.media_bucket_name
}

output "uploads_bucket_name" {
  description = "S3 bucket name for bulk upload objects."
  value       = local.uploads_bucket_name
}

output "reports_bucket_name" {
  description = "S3 bucket name for generated reports."
  value       = local.reports_bucket_name
}
