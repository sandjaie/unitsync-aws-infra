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

variable "cac_domain_name" {
  description = "Wildcard CAC tenant DNS name."
  type        = string
}

variable "admin_domain_name" {
  description = "Platform Admin frontend DNS name."
  type        = string
}

variable "docs_domain_name" {
  description = "Docs site DNS name."
  type        = string
}

variable "alb_certificate_region" {
  description = "Region where the ALB certificate is created."
  type        = string
}

variable "cloudfront_certificate_region" {
  description = "Region where CloudFront certificates are created. Must be us-east-1."
  type        = string

  validation {
    condition     = var.cloudfront_certificate_region == "us-east-1"
    error_message = "cloudfront_certificate_region must be us-east-1."
  }
}
