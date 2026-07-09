output "bucket_name" {
  description = "Shared frontend artifacts S3 bucket name."
  value       = module.artifacts.bucket_name
}

output "bucket_arn" {
  description = "Shared frontend artifacts S3 bucket ARN."
  value       = module.artifacts.bucket_arn
}

output "frontend_object_arn_prefix" {
  description = "ARN prefix for objects under frontend/."
  value       = module.artifacts.frontend_object_arn_prefix
}
