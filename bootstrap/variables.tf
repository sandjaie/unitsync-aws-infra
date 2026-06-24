variable "aws_region" {
  description = "AWS region for bootstrap resources."
  type        = string
  default     = "ap-south-1"
}

variable "project_prefix" {
  description = "Short project prefix used in AWS names."
  type        = string
  default     = "us"
}

variable "project_name" {
  description = "Human-readable project name used in tags."
  type        = string
  default     = "UnitSync"
}

variable "env_slug" {
  description = "Environment slug for the workload account being bootstrapped."
  type        = string
  default     = "stg"
}

variable "state_bucket_name" {
  description = "S3 bucket that stores OpenTofu state."
  type        = string
  default     = "us-tfstate-stg-ap-south-1-reg-01"
}

variable "enable_state_kms" {
  description = "Whether to encrypt the state bucket with a customer-managed KMS key. When false, the bucket uses SSE-S3."
  type        = bool
  default     = true
}

variable "github_owner" {
  description = "GitHub repository owner allowed to assume the CI plan role."
  type        = string
  default     = "sandjaie"
}

variable "github_repo" {
  description = "GitHub repository name allowed to assume the CI plan role."
  type        = string
  default     = "unitsync-aws-infra"
}
