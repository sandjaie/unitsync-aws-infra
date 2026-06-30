output "media_bucket_name" {
  description = "S3 bucket name for media objects."
  value       = aws_s3_bucket.this["media"].id
}

output "uploads_bucket_name" {
  description = "S3 bucket name for bulk upload objects."
  value       = aws_s3_bucket.this["uploads"].id
}

output "reports_bucket_name" {
  description = "S3 bucket name for generated reports."
  value       = aws_s3_bucket.this["reports"].id
}

output "media_bucket_arn" {
  description = "S3 bucket ARN for media objects."
  value       = aws_s3_bucket.this["media"].arn
}

output "uploads_bucket_arn" {
  description = "S3 bucket ARN for bulk upload objects."
  value       = aws_s3_bucket.this["uploads"].arn
}

output "reports_bucket_arn" {
  description = "S3 bucket ARN for generated reports."
  value       = aws_s3_bucket.this["reports"].arn
}
