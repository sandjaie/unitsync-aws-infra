output "vpc_id" {
  description = "VPC ID."
  value       = null
}

output "public_subnet_ids" {
  description = "Public subnet IDs."
  value       = []
}

output "private_subnet_ids" {
  description = "Private subnet IDs."
  value       = []
}

output "backend_subnet_ids" {
  description = "Subnet IDs selected for backend ECS tasks."
  value       = []
}

output "alb_sg_id" {
  description = "ALB security group ID."
  value       = null
}

output "backend_sg_id" {
  description = "Backend service security group ID."
  value       = null
}

output "database_sg_id" {
  description = "Database security group ID."
  value       = null
}

output "redis_sg_id" {
  description = "Redis security group ID."
  value       = null
}
