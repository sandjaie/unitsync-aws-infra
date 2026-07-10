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

variable "security_group_id" {
  description = "Database security group ID."
  type        = string
}

variable "engine_version" {
  description = "Postgres engine version (major or major.minor). Production must be major 18+."
  type        = string
  default     = "16"

  validation {
    condition     = var.env != "production" || tonumber(split(".", var.engine_version)[0]) >= 18
    error_message = "Production PostgreSQL must use major version 18 or higher (e.g. 18.4). Staging may remain on 16 until an intentional upgrade."
  }
}

variable "instance_class" {
  description = "RDS instance class."
  type        = string
  default     = "db.t4g.micro"
}

variable "allocated_storage" {
  description = "Allocated storage in GiB."
  type        = number
  default     = 20
}

variable "db_name" {
  description = "Initial database name created on the instance."
  type        = string
  default     = "unitsync"
}

variable "deletion_protection" {
  description = "Enable deletion protection on the instance. Defaults to true in production, false otherwise (override if needed)."
  type        = bool
  default     = null
}

variable "skip_final_snapshot" {
  description = "Skip the final snapshot on destroy. Defaults to false in production (snapshot is taken), true otherwise (override if needed)."
  type        = bool
  default     = null
}

