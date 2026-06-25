output "cluster_name" {
  description = "ECS cluster name."
  value       = local.cluster_name
}

output "service_name" {
  description = "ECS service name."
  value       = local.service_name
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

