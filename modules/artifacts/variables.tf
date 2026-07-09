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

variable "build_account_ids" {
  description = "AWS account IDs allowed to write frontend build artifacts (s3:PutObject on frontend/* only). Deploy accounts must not be listed here."
  type        = list(string)
  default     = []
}

variable "deploy_account_ids" {
  description = "AWS account IDs allowed to read frontend build artifacts (s3:GetObject + prefix-scoped s3:ListBucket). Never grant s3:PutObject to these accounts."
  type        = list(string)
  default     = []
}

variable "frontend_artifact_expiration_days" {
  description = "Days after which objects under frontend/ expire. Write-once keys; lifecycle is a flat blanket expiry until rollback retention is refined."
  type        = number
  default     = 90
}
