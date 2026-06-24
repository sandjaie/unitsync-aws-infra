locals {
  runtime_secret_name      = "/${var.project_prefix}/${var.env_slug}/backend/runtime"
  config_parameter_prefix  = "/${var.project_prefix}/${var.env_slug}/backend/config"
  runtime_secret_full_name = "${var.name_prefix}-secrets-manager-backend-runtime-reg-01"

  runtime_secret_keys = [
    "WHATSAPP_APP_SECRET",
    "WHATSAPP_VERIFY_TOKEN",
    "WHATSAPP_ACCESS_TOKEN",
    "PG_PASSWORD",
    "REDIS_PASSWORD",
    "PLATFORM_TOTP_ENCRYPTION_KEY",
    "MSG91_AUTH_KEY",
    "SENTRY_BACKEND_DSN",
  ]

  non_rotating_secret_keys = [
    "PLATFORM_TOTP_ENCRYPTION_KEY",
  ]

  config_parameter_names = {
    PGHOST                          = "${local.config_parameter_prefix}/PGHOST"
    PGPORT                          = "${local.config_parameter_prefix}/PGPORT"
    PGDATABASE                      = "${local.config_parameter_prefix}/PGDATABASE"
    PG_USER                         = "${local.config_parameter_prefix}/PG_USER"
    PG_CA_CERT_PATH                 = "${local.config_parameter_prefix}/PG_CA_CERT_PATH"
    REDIS_HOST                      = "${local.config_parameter_prefix}/REDIS_HOST"
    REDIS_PORT                      = "${local.config_parameter_prefix}/REDIS_PORT"
    REDIS_TLS                       = "${local.config_parameter_prefix}/REDIS_TLS"
    REDIS_CA_CERT_PATH              = "${local.config_parameter_prefix}/REDIS_CA_CERT_PATH"
    NODE_ENV                        = "${local.config_parameter_prefix}/NODE_ENV"
    UNITSYNC_ENV                    = "${local.config_parameter_prefix}/UNITSYNC_ENV"
    PORT                            = "${local.config_parameter_prefix}/PORT"
    LOG_LEVEL                       = "${local.config_parameter_prefix}/LOG_LEVEL"
    BASE_DOMAIN                     = "${local.config_parameter_prefix}/BASE_DOMAIN"
    MULTI_SOCIETY_HOSTING           = "${local.config_parameter_prefix}/MULTI_SOCIETY_HOSTING"
    WHATSAPP_PHONE_NUMBER_ID        = "${local.config_parameter_prefix}/WHATSAPP_PHONE_NUMBER_ID"
    WHATSAPP_BUSINESS_ACCOUNT_ID    = "${local.config_parameter_prefix}/WHATSAPP_BUSINESS_ACCOUNT_ID"
    WHATSAPP_PUBLIC_PHONE_E164      = "${local.config_parameter_prefix}/WHATSAPP_PUBLIC_PHONE_E164"
    WHATSAPP_TOKEN_CHECK_TIMEOUT_MS = "${local.config_parameter_prefix}/WHATSAPP_TOKEN_CHECK_TIMEOUT_MS"
    S3_ENDPOINT                     = "${local.config_parameter_prefix}/S3_ENDPOINT"
    AWS_REGION                      = "${local.config_parameter_prefix}/AWS_REGION"
    MEDIA_BUCKET                    = "${local.config_parameter_prefix}/MEDIA_BUCKET"
    BULK_UPLOAD_STORAGE_MODE        = "${local.config_parameter_prefix}/BULK_UPLOAD_STORAGE_MODE"
    BULK_UPLOAD_UPLOADS_BUCKET      = "${local.config_parameter_prefix}/BULK_UPLOAD_UPLOADS_BUCKET"
    BULK_UPLOAD_REPORTS_BUCKET      = "${local.config_parameter_prefix}/BULK_UPLOAD_REPORTS_BUCKET"
    BULK_UPLOAD_WORKER_INTERVAL_MS  = "${local.config_parameter_prefix}/BULK_UPLOAD_WORKER_INTERVAL_MS"
    BULK_UPLOAD_STALE_JOB_MINUTES   = "${local.config_parameter_prefix}/BULK_UPLOAD_STALE_JOB_MINUTES"
    EMAIL_DELIVERY_MODE             = "${local.config_parameter_prefix}/EMAIL_DELIVERY_MODE"
    EMAIL_PROVIDER                  = "${local.config_parameter_prefix}/EMAIL_PROVIDER"
    EMAIL_FROM_ADDRESS              = "${local.config_parameter_prefix}/EMAIL_FROM_ADDRESS"
    EMAIL_TIMEOUT_MS                = "${local.config_parameter_prefix}/EMAIL_TIMEOUT_MS"
    EMAIL_DRY_RUN                   = "${local.config_parameter_prefix}/EMAIL_DRY_RUN"
    SMS_FALLBACK_ENABLED            = "${local.config_parameter_prefix}/SMS_FALLBACK_ENABLED"
    MSG91_DLT_TEMPLATE_ID           = "${local.config_parameter_prefix}/MSG91_DLT_TEMPLATE_ID"
    MSG91_SENDER_ID                 = "${local.config_parameter_prefix}/MSG91_SENDER_ID"
    SMS_PROVIDER_TIMEOUT_MS         = "${local.config_parameter_prefix}/SMS_PROVIDER_TIMEOUT_MS"
    SENTRY_ENVIRONMENT              = "${local.config_parameter_prefix}/SENTRY_ENVIRONMENT"
    SENTRY_TRACES_SAMPLE_RATE       = "${local.config_parameter_prefix}/SENTRY_TRACES_SAMPLE_RATE"
    ENABLE_API_DOCS                 = "${local.config_parameter_prefix}/ENABLE_API_DOCS"
    ENABLE_DEV_ROUTES               = "${local.config_parameter_prefix}/ENABLE_DEV_ROUTES"
    DEV_ROUTES_ALLOWED_IPS          = "${local.config_parameter_prefix}/DEV_ROUTES_ALLOWED_IPS"
    PLATFORM_LEAD_OPERATOR_IDS      = "${local.config_parameter_prefix}/PLATFORM_LEAD_OPERATOR_IDS"
  }
}
