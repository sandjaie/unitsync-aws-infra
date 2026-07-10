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
variable "private_subnet_ids" {
  description = "Private subnet IDs."
  type        = list(string)
}
variable "database_sg_id" {
  description = "Database security group ID."
  type        = string
}

variable "engine_version" {
  description = "Postgres engine version (major or major.minor). Production must be major 18+."
  type        = string
  default     = "16"
}
