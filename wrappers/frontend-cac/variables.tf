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

variable "cac_domain_name" {
  description = "CAC wildcard tenant DNS name."
  type        = string
}
variable "cac_certificate_arn" {
  description = "CloudFront ACM certificate ARN for CAC."
  type        = string
}

variable "route53_hosted_zone_id" {
  description = "Shared-account Route 53 hosted zone ID for unitsync.one."
  type        = string
}

variable "shared_dns_aws_profile" {
  description = "AWS CLI profile for the shared account that owns the Route 53 hosted zone."
  type        = string
}

variable "manage_cac_dns_record" {
  description = "When true, publish the CAC wildcard A alias record in the shared hosted zone."
  type        = bool
  default     = true
}
