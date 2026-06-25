output "vpc_id" {
  description = "VPC ID."
  value       = aws_vpc.main.id
}

output "public_subnet_ids" {
  description = "Public subnet IDs."
  value       = [for s in aws_subnet.public : s.id]
}

output "private_subnet_ids" {
  description = "Private data subnet IDs (consumed by RDS/Redis subnet groups)."
  value       = [for s in aws_subnet.private_data : s.id]
}

output "backend_subnet_ids" {
  description = "Subnet IDs selected for backend ECS tasks."
  value       = var.fargate_subnet_tier == "public" ? [for s in aws_subnet.public : s.id] : [for s in aws_subnet.private_app : s.id]
}

output "alb_sg_id" {
  description = "ALB security group ID."
  value       = aws_security_group.alb.id
}

output "backend_sg_id" {
  description = "Backend service security group ID."
  value       = aws_security_group.backend.id
}

output "database_sg_id" {
  description = "Database security group ID."
  value       = aws_security_group.database.id
}

output "redis_sg_id" {
  description = "Redis security group ID."
  value       = aws_security_group.redis.id
}
