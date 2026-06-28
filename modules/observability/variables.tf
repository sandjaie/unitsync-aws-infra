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

variable "alb_arn_suffix" {
  description = "ALB ARN suffix."
  type        = string
}

variable "alb_5xx_threshold" {
  description = "Number of ALB 5xx responses (sum over 5 min) that triggers the alarm."
  type        = number
  default     = 10
}

variable "alb_unhealthy_host_threshold" {
  description = "Unhealthy host count at or above which the ALB alarm triggers."
  type        = number
  default     = 1
}
