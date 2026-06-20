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

variable "domain_name" {
  description = "Base hosted zone name."
  type        = string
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
  description = "Platform admin frontend DNS name."
  type        = string
}

variable "docs_domain_name" {
  description = "Docs site DNS name."
  type        = string
}

variable "alb_dns_name" {
  description = "ALB DNS name."
  type        = string
}

variable "alb_zone_id" {
  description = "ALB Route 53 zone ID."
  type        = string
}

variable "cac_cf_domain" {
  description = "CAC CloudFront domain name."
  type        = string
}

variable "admin_cf_domain" {
  description = "Platform admin CloudFront domain name."
  type        = string
}

variable "docs_cf_domain" {
  description = "Docs site CloudFront domain name."
  type        = string
}
