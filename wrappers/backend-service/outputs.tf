output "ecs_cluster_name" {
  description = "ECS cluster name."
  value       = module.ecs_service.cluster_name
}

output "ecs_cluster_arn" {
  description = "ECS cluster ARN."
  value       = module.ecs_service.cluster_arn
}

output "ecs_service_name" {
  description = "ECS service name."
  value       = module.ecs_service.service_name
}

output "ecs_service_arn" {
  description = "Backend ECS service ARN."
  value       = module.ecs_service.service_arn
}

output "backend_task_family" {
  description = "Backend ECS task definition family."
  value       = module.ecs_service.backend_task_family
}

output "flyway_task_family" {
  description = "Flyway ECS task definition family."
  value       = module.ecs_service.flyway_task_family
}

output "ecs_execution_role_arn" {
  description = "ECS task execution role ARN."
  value       = module.ecs_service.execution_role_arn
}

output "ecs_task_role_arn" {
  description = "ECS task role ARN."
  value       = module.ecs_service.task_role_arn
}

output "backend_log_group_arn" {
  description = "CloudWatch log group ARN for the backend service."
  value       = module.ecs_service.backend_log_group_arn
}

output "flyway_log_group_arn" {
  description = "CloudWatch log group ARN for Flyway migrations."
  value       = module.ecs_service.flyway_log_group_arn
}

output "task_cpu" {
  description = "Fargate CPU units used by backend and Flyway task definitions."
  value       = module.ecs_service.task_cpu
}

output "task_memory" {
  description = "Fargate memory in MiB used by backend and Flyway task definitions."
  value       = module.ecs_service.task_memory
}

output "container_port" {
  description = "Backend container and ALB target port."
  value       = module.ecs_service.container_port
}

output "assign_public_ip" {
  description = "Whether Fargate tasks receive public IP addresses."
  value       = module.ecs_service.assign_public_ip
}
