output "bucket_name" {
  description = "Shared frontend artifacts S3 bucket name."
  value       = aws_s3_bucket.this.id
}

output "bucket_arn" {
  description = "Shared frontend artifacts S3 bucket ARN."
  value       = aws_s3_bucket.this.arn
}

output "frontend_object_arn_prefix" {
  description = "ARN prefix for objects under frontend/ (for IAM policy Resource lists)."
  value       = "${aws_s3_bucket.this.arn}/frontend/*"
}
