output "cluster_name" {
  description = "ECS cluster name."
  value       = local.cluster_name
}

output "cluster_arn" {
  description = "ECS cluster ARN."
  value       = aws_ecs_cluster.this.arn
}

output "service_name" {
  description = "ECS service name."
  value       = local.service_name
}

output "service_arn" {
  description = "Backend ECS service ARN."
  value       = aws_ecs_service.backend.id
}

output "backend_task_family" {
  description = "Backend ECS task definition family."
  value       = local.task_family
}

output "flyway_task_family" {
  description = "Flyway ECS task definition family."
  value       = local.flyway_task_family
}

output "backend_log_group_arn" {
  description = "CloudWatch log group ARN for the backend service."
  value       = aws_cloudwatch_log_group.backend.arn
}

output "flyway_log_group_arn" {
  description = "CloudWatch log group ARN for Flyway migrations."
  value       = aws_cloudwatch_log_group.flyway.arn
}

output "backend_task_definition_arn" {
  description = "Backend ECS task definition ARN."
  value       = aws_ecs_task_definition.backend.arn
}

output "flyway_task_definition_arn" {
  description = "Flyway one-shot migration task definition ARN."
  value       = aws_ecs_task_definition.flyway.arn
}

output "execution_role_arn" {
  description = "ECS task execution role ARN."
  value       = aws_iam_role.execution.arn
}

output "task_role_arn" {
  description = "ECS task (application) role ARN."
  value       = aws_iam_role.task.arn
}

output "task_cpu" {
  description = "Fargate CPU units used by backend and Flyway task definitions."
  value       = var.task_cpu
}

output "task_memory" {
  description = "Fargate memory in MiB used by backend and Flyway task definitions."
  value       = var.task_memory
}

output "container_port" {
  description = "Backend container and ALB target port."
  value       = var.container_port
}

output "assign_public_ip" {
  description = "Whether Fargate tasks receive public IP addresses."
  value       = var.assign_public_ip
}

