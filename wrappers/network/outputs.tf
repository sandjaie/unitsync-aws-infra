output "vpc_id" {
  description = "VPC ID."
  value       = module.network.vpc_id
}

output "public_subnet_ids" {
  description = "Public subnet IDs."
  value       = module.network.public_subnet_ids
}

output "private_subnet_ids" {
  description = "Private subnet IDs."
  value       = module.network.private_subnet_ids
}

output "backend_subnet_ids" {
  description = "Subnet IDs selected for backend ECS tasks."
  value       = module.network.backend_subnet_ids
}

output "alb_sg_id" {
  description = "ALB security group ID."
  value       = module.network.alb_sg_id
}

output "backend_sg_id" {
  description = "Backend service security group ID."
  value       = module.network.backend_sg_id
}

output "database_sg_id" {
  description = "Database security group ID."
  value       = module.network.database_sg_id
}

output "redis_sg_id" {
  description = "Redis security group ID."
  value       = module.network.redis_sg_id
}
