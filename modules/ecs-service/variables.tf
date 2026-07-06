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

variable "assign_public_ip" {
  description = "Whether ECS Fargate tasks should receive public IP addresses."
  type        = bool
}

variable "security_group_id" {
  description = "Backend service security group ID."
  type        = string
}

variable "target_group_arn" {
  description = "ALB target group ARN."
  type        = string
}

variable "repository_url" {
  description = "ECR repository URL."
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

variable "database_url_secret_arn" {
  description = "ARN of the IaC-composed DATABASE_URL secret from app-config."
  type        = string
}

variable "api_public_base_url" {
  description = "Public base URL for the backend API (e.g. https://api.stg.unitsync.one). Derived from env.hcl, same as base_domain — see decisions §7 Tier 2."
  type        = string
}

variable "platform_admin_origin" {
  description = "Origin of the platform admin SPA (e.g. https://platform.stg.unitsync.one). Derived from env.hcl, same as base_domain — see decisions §7 Tier 2."
  type        = string
}

variable "database_password_secret_arn" {
  description = "Secrets Manager secret ARN containing the RDS managed master user password JSON."
  type        = string
}

variable "redis_auth_token_secret_arn" {
  description = "Secrets Manager secret ARN containing the Valkey/Redis auth token."
  type        = string
}

variable "database_endpoint" {
  description = "Database endpoint."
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

# --------------------------------------------------------------------------- #
# Runtime sizing / image / service inputs (all defaulted so the wrapper and
# terragrunt envs keep validating unchanged).
# --------------------------------------------------------------------------- #

variable "task_cpu" {
  description = "Fargate task CPU units for the backend task definition."
  type        = string
  default     = "512"
}

variable "task_memory" {
  description = "Fargate task memory (MiB) for the backend task definition."
  type        = string
  default     = "1024"
}

variable "image_tag" {
  description = "Container image tag deployed for the backend service."
  type        = string

  validation {
    condition     = trimspace(var.image_tag) != "" && var.image_tag != "latest"
    error_message = "image_tag must be a concrete immutable tag, not latest."
  }
}

variable "container_port" {
  description = "Container port the backend listens on (and ALB target port)."
  type        = number
  default     = 3000
}

variable "desired_count" {
  description = "Number of backend tasks. Always-on per decisions §9 (no scale-to-zero)."
  type        = number
  default     = 1

  validation {
    condition     = var.desired_count >= 1
    error_message = "desired_count must be >= 1: the backend runs in-process cron/workers and must stay always-on (no scale-to-zero)."
  }
}

variable "health_check_grace_period_seconds" {
  description = "Grace period before the ALB health check can fail a newly started task."
  type        = number
  default     = 60
}

variable "enable_execute_command" {
  description = "Enable ECS Exec (SSM session) on the backend service."
  type        = bool
  default     = false
}

variable "migrate_repository_url" {
  description = "ECR repository URL for the dedicated Flyway migration image (Flyway CLI + this release's SQL migration files)."
  type        = string
}

variable "flyway_image_tag" {
  description = "Immutable tag of the migration image in migrate_repository_url to run for this release's schema migration."
  type        = string

  validation {
    condition     = trimspace(var.flyway_image_tag) != "" && var.flyway_image_tag != "latest"
    error_message = "flyway_image_tag must be a concrete immutable tag, not latest."
  }
}
