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

  validation {
    condition     = contains(["stg", "prod", "shared"], var.env_slug)
    error_message = "env_slug must be one of: stg, prod, shared."
  }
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

variable "state_reader_account_ids" {
  description = "AWS account IDs granted cross-account read (s3:GetObject + kms:Decrypt) on this bucket's shared/* state objects. Set only on the shared account bootstrap so staging/production can resolve the Terragrunt \"registry\" dependency; leave empty elsewhere."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for id in var.state_reader_account_ids : can(regex("^[0-9]{12}$", id))])
    error_message = "Replace each reader placeholder with a 12-digit AWS account ID."
  }
}
