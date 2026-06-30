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

variable "enable_voice_ivr" {
  description = "Provision Voice IVR runtime secret keys."
  type        = bool
  default     = false
}

variable "enable_expo" {
  description = "Provision the EXPO_ACCESS_TOKEN runtime secret key."
  type        = bool
  default     = false
}

variable "enable_email_provider_key" {
  description = "Provision the email-provider API key runtime secret."
  type        = bool
  default     = false
}

variable "email_provider_key_name" {
  description = "Exact runtime secret key name for the email-provider API key."
  type        = string
  default     = ""
}
