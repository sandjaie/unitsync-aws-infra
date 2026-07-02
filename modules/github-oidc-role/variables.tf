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
  description = "GitHub organization or user that owns the repository."
  type        = string
}

variable "github_repo" {
  description = "GitHub repository name."
  type        = string
}

variable "github_environment" {
  description = "GitHub Environment name used by deployment jobs."
  type        = string
}

variable "role_name" {
  description = "IAM role name that GitHub Actions will assume."
  type        = string
}

variable "managed_policy_arns" {
  description = "AWS managed policy ARNs attached to the CI/CD role."
  type        = list(string)
  default = [
    "arn:aws:iam::aws:policy/AdministratorAccess",
  ]
}

variable "github_oidc_thumbprint" {
  description = "Thumbprint for token.actions.githubusercontent.com."
  type        = string
  default     = "6938fd4d98bab03faadb97b34396831e3780aea1"
}
