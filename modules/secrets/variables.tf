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

variable "database_endpoint" {
  description = "Postgres endpoint from the postgres stack. With database_password_secret_arn, IaC composes DATABASE_URL into a dedicated secret."
  type        = string
  default     = ""
}

variable "database_password_secret_arn" {
  description = "Secrets Manager ARN for the RDS managed master user password JSON from the postgres stack."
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

variable "base_domain" {
  description = "Base domain for this environment (e.g. stg.unitsync.one)."
  type        = string
}

variable "api_public_base_url" {
  description = "Deprecated: was used for SSM seeding; URLs are now Tier 2 generated env in backend-service."
  type        = string
  default     = ""
}

variable "platform_admin_origin" {
  description = "Deprecated: was used for SSM seeding; URLs are now Tier 2 generated env in backend-service."
  type        = string
  default     = ""
}

variable "enable_sms" {
  description = "Provision the MSG91_AUTH_KEY runtime secret key. Off in staging until SMS fallback is enabled."
  type        = bool
  default     = false
}

variable "enable_sentry" {
  description = "Provision the SENTRY_BACKEND_DSN runtime secret key. Off until Sentry is wired up."
  type        = bool
  default     = false
}

variable "enable_whatsapp_registration" {
  description = "Provision the WHATSAPP_REGISTRATION_PIN runtime secret key. Only needed while registering the WhatsApp number."
  type        = bool
  default     = false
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

