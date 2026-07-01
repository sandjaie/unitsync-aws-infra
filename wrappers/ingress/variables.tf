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
variable "api_certificate_arn" {
  description = "ACM certificate ARN for the API ALB listener."
  type        = string
}
variable "vpc_id" {
  description = "VPC ID."
  type        = string
}
variable "public_subnet_ids" {
  description = "Public subnet IDs for the internet-facing ALB."
  type        = list(string)
}
variable "alb_sg_id" {
  description = "ALB security group ID."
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

variable "manage_api_dns_record" {
  description = "When true, publish the api.<env> A alias record in the shared hosted zone."
  type        = bool
  default     = true
}
