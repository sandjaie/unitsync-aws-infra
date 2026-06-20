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
