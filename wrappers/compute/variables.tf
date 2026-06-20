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

variable "api_domain_name" {
  description = "API DNS name."
  type        = string
}

variable "vpc_id" {
  description = "VPC ID."
  type        = string
}

variable "public_subnet_ids" {
  description = "Public subnet IDs for ALB."
  type        = list(string)
}

variable "backend_subnet_ids" {
  description = "Subnet IDs for ECS tasks."
  type        = list(string)
}

variable "fargate_assign_public_ip" {
  description = "Whether ECS Fargate tasks should receive public IP addresses."
  type        = bool
}

variable "alb_sg_id" {
  description = "ALB security group ID."
  type        = string
}

variable "backend_sg_id" {
  description = "Backend service security group ID."
  type        = string
}

variable "api_certificate_arn" {
  description = "ACM certificate ARN for the API ALB listener."
  type        = string
}

variable "database_endpoint" {
  description = "Database endpoint consumed by the backend."
  type        = string
}

variable "redis_endpoint" {
  description = "Redis endpoint consumed by the backend."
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
