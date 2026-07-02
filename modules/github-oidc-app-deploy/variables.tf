variable "env" {
  description = "Long environment name."
  type        = string
}

variable "env_slug" {
  description = "Short environment slug used in AWS names."
  type        = string
}

variable "aws_region" {
  description = "AWS region for this environment."
  type        = string
}

variable "project_prefix" {
  description = "Short project prefix used in AWS names."
  type        = string
}

variable "project_name" {
  description = "Human-readable project name used in tags."
  type        = string
}

variable "name_prefix" {
  description = "Common readable name prefix: us-<env>-<region>."
  type        = string
}

variable "tags" {
  description = "Additional tags applied to resources."
  type        = map(string)
  default     = {}
}

variable "github_org" {
  description = "GitHub organization or user that owns the application repository."
  type        = string
}

variable "github_repo" {
  description = "GitHub application repository name."
  type        = string
}

variable "github_environment" {
  description = "GitHub Environment name used by application deploy jobs."
  type        = string
}

variable "role_name" {
  description = "IAM role name that GitHub Actions will assume for app deploys."
  type        = string
}

variable "ecr_repository_arns" {
  description = "ECR repository ARNs the deploy pipeline may push to (shared-account repos)."
  type        = list(string)
}

variable "ecs_cluster_arn" {
  description = "ECS cluster ARN for RunTask and service updates."
  type        = string
}

variable "ecs_service_arn" {
  description = "Backend ECS service ARN."
  type        = string
}

variable "backend_task_definition_arn_pattern" {
  description = "Task definition ARN pattern for the backend family (include :* suffix)."
  type        = string
}

variable "flyway_task_definition_arn_pattern" {
  description = "Task definition ARN pattern for the Flyway migrate family (include :* suffix)."
  type        = string
}

variable "ecs_execution_role_arn" {
  description = "ECS task execution role ARN (iam:PassRole target)."
  type        = string
}

variable "ecs_task_role_arn" {
  description = "ECS task role ARN (iam:PassRole target)."
  type        = string
}

variable "enable_frontend_deploy" {
  description = "Grant S3 frontend bucket and CloudFront invalidation permissions. Set true after frontend stacks are applied."
  type        = bool
  default     = false
}

variable "frontend_bucket_object_arns" {
  description = "S3 bucket and object ARNs for frontend deploy buckets."
  type        = list(string)
  default     = []
}

variable "cloudfront_distribution_arns" {
  description = "CloudFront distribution ARNs for invalidation. Omit (empty list) until distributions exist."
  type        = list(string)
  default     = []
}

variable "backend_log_group_arn" {
  description = "CloudWatch log group ARN for the backend service."
  type        = string
}
