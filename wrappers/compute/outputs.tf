output "repository_url" {
  description = "Backend ECR repository URL."
  value       = module.ecr.repository_url
}

output "queue_url" {
  description = "WhatsApp outbound queue URL."
  value       = module.sqs.queue_url
}

output "alb_dns_name" {
  description = "ALB DNS name."
  value       = module.alb.dns_name
}

output "alb_zone_id" {
  description = "ALB Route 53 zone ID."
  value       = module.alb.zone_id
}

output "alb_arn_suffix" {
  description = "ALB ARN suffix for CloudWatch metrics."
  value       = module.alb.arn_suffix
}

output "ecs_cluster_name" {
  description = "ECS cluster name."
  value       = module.ecs_service.cluster_name
}

output "ecs_service_name" {
  description = "ECS service name."
  value       = module.ecs_service.service_name
}

