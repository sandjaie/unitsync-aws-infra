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

variable "base_domain" {
  description = "Base domain for this environment (e.g. stg.unitsync.one)."
  type        = string
}

variable "database_endpoint" {
  description = "Postgres endpoint from the postgres stack."
  type        = string
  default     = ""
}

variable "database_password_secret_arn" {
  description = "RDS managed master user password secret ARN from the postgres stack."
  type        = string
  default     = ""
}

variable "database_port" {
  description = "Postgres port."
  type        = number
  default     = 5432
}

variable "database_name" {
  description = "Postgres database name."
  type        = string
  default     = "unitsync"
}

variable "database_username" {
  description = "Postgres application user."
  type        = string
  default     = "app"
}

variable "api_public_base_url" {
  description = "Deprecated: URLs are Tier 2 generated env in backend-service."
  type        = string
  default     = ""
}

variable "platform_admin_origin" {
  description = "Deprecated: URLs are Tier 2 generated env in backend-service."
  type        = string
  default     = ""
}

variable "enable_sms" {
  description = "Provision the MSG91_AUTH_KEY runtime secret key (SMS fallback)."
  type        = bool
  default     = false
}

variable "enable_sentry" {
  description = "Provision the SENTRY_BACKEND_DSN runtime secret key."
  type        = bool
  default     = false
}

variable "enable_whatsapp_registration" {
  description = "Provision the WHATSAPP_REGISTRATION_PIN runtime secret key."
  type        = bool
  default     = false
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
