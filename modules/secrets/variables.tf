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
  description = "Provision Voice IVR runtime secret keys (VOICE_IVR_*). Off in staging until the provider is enabled."
  type        = bool
  default     = false
}

variable "enable_expo" {
  description = "Provision the EXPO_ACCESS_TOKEN runtime secret key. Likely first to flip on for unitsync-guard-android in staging."
  type        = bool
  default     = false
}

variable "enable_email_provider_key" {
  description = "Provision the email-provider API key runtime secret. Requires email_provider_key_name."
  type        = bool
  default     = false
}

variable "email_provider_key_name" {
  description = "Exact runtime secret key name for the email-provider API key. Must be supplied by core before enabling (do not guess)."
  type        = string
  default     = ""

  validation {
    condition     = !var.enable_email_provider_key || trimspace(var.email_provider_key_name) != ""
    error_message = "email_provider_key_name must be set when enable_email_provider_key is true."
  }
}

