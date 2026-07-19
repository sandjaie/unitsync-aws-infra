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

variable "vpc_id" {
  description = "VPC ID."
  type        = string
}
variable "backend_subnet_ids" {
  description = "Subnet IDs selected for backend ECS tasks."
  type        = list(string)
}
variable "fargate_assign_public_ip" {
  description = "Whether ECS Fargate tasks should receive public IP addresses."
  type        = bool
}
variable "backend_sg_id" {
  description = "Backend service security group ID."
  type        = string
}
variable "target_group_arn" {
  description = "Backend ALB target group ARN."
  type        = string
}
variable "repository_url" {
  description = "Backend ECR repository URL."
  type        = string
}
variable "migrate_repository_url" {
  description = "ECR repository URL for the dedicated Flyway migration image."
  type        = string
}
variable "flyway_image_tag" {
  description = "Immutable tag of the migration image to run for this release's schema migration."
  type        = string
}
variable "queue_url" {
  description = "WhatsApp outbound queue URL."
  type        = string
}
variable "queue_arn" {
  description = "WhatsApp outbound queue ARN for task IAM policies."
  type        = string
}
variable "runtime_secret_name" {
  description = "Secrets Manager secret name for backend runtime secrets."
  type        = string
}
variable "runtime_secret_arn" {
  description = "Concrete Secrets Manager secret ARN for backend runtime secrets."
  type        = string
}
variable "database_url_secret_arn" {
  description = "ARN of the IaC-composed DATABASE_URL secret from app-config."
  type        = string
}
variable "config_parameter_prefix" {
  description = "SSM Parameter Store prefix for non-secret backend runtime configuration."
  type        = string
}
variable "config_parameter_names" {
  description = "SSM Parameter Store names for non-secret backend runtime configuration, keyed by env var name."
  type        = map(string)
}
variable "base_domain" {
  description = "Base domain for the environment."
  type        = string
}
variable "api_public_base_url" {
  description = "Public base URL for the backend API."
  type        = string
}
variable "platform_admin_origin" {
  description = "Origin of the platform admin SPA."
  type        = string
}
variable "database_password_secret_arn" {
  description = "Secrets Manager secret ARN containing the RDS managed master user password JSON."
  type        = string
}
variable "redis_auth_token_secret_arn" {
  description = "Secrets Manager secret ARN containing the Valkey auth token."
  type        = string
}
variable "database_endpoint" {
  description = "Postgres endpoint."
  type        = string
}
variable "redis_endpoint" {
  description = "Redis endpoint."
  type        = string
}
variable "media_bucket_name" {
  description = "S3 bucket name for media objects."
  type        = string
}
variable "uploads_bucket_name" {
  description = "S3 bucket name for bulk upload objects."
  type        = string
}
variable "reports_bucket_name" {
  description = "S3 bucket name for generated reports."
  type        = string
}
variable "image_tag" {
  description = "Concrete immutable backend image tag to deploy."
  type        = string
}

variable "task_cpu" {
  description = "Fargate task CPU units for backend and Flyway task definitions."
  type        = string
  default     = "512"
}

variable "task_memory" {
  description = "Fargate task memory (MiB) for backend and Flyway task definitions."
  type        = string
  default     = "1024"
}

variable "enable_execute_command" {
  description = "Enable ECS Exec (SSM session) on the backend service."
  type        = bool
  default     = false
}
