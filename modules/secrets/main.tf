locals {
  runtime_secret_name      = "/${var.project_prefix}/${var.env_slug}/backend/runtime"
  config_parameter_prefix  = "/${var.project_prefix}/${var.env_slug}/backend/config"
  runtime_secret_full_name = "${var.name_prefix}-secrets-manager-backend-runtime-reg-01"

  # Always-on runtime secret keys (see docs/design/aws-staging-decisions.md §5/§6).
  # IaC owns only the NAMES of these keys; values are set out of band. The secret
  # itself is a single JSON blob in Secrets Manager keyed by these names.
  #
  # DATABASE_URL is first-class here (decision G1): the app reads only DATABASE_URL,
  # composed as postgres://app:<PG_PASSWORD>@<rds-host>:5432/<db>?sslmode=require by
  # the controlled deploy step. The discrete PGHOST/PGPORT/PGDATABASE/PG_USER path
  # has been removed from the config contract. PG_PASSWORD is retained as the source
  # value the deploy step uses to compose DATABASE_URL.
  base_runtime_secret_keys = [
    "WHATSAPP_APP_SECRET",
    "WHATSAPP_VERIFY_TOKEN",
    "WHATSAPP_ACCESS_TOKEN",
    "PG_PASSWORD",
    "DATABASE_URL",
    "REDIS_PASSWORD",
    "PLATFORM_TOTP_ENCRYPTION_KEY",
    "MSG91_AUTH_KEY",
    "SENTRY_BACKEND_DSN",
    "SESSION_SECRET",
  ]

  # Conditional keys — only present when the provider is enabled in staging. All
  # default off (see variables). Expo is the most likely to flip on first
  # (unitsync-guard-android runs in staging mode).
  voice_ivr_secret_keys = var.enable_voice_ivr ? [
    "VOICE_IVR_AUTH_TOKEN",
    "VOICE_IVR_WEBHOOK_SECRET",
    "VOICE_IVR_FINGERPRINT_SECRET",
  ] : []

  expo_secret_keys = var.enable_expo ? ["EXPO_ACCESS_TOKEN"] : []

  # Email provider API key name must be supplied by core before enabling
  # (the exact env var name is provider-specific — do not guess).
  email_provider_secret_keys = var.enable_email_provider_key ? [var.email_provider_key_name] : []

  runtime_secret_keys = concat(
    local.base_runtime_secret_keys,
    local.voice_ivr_secret_keys,
    local.expo_secret_keys,
    local.email_provider_secret_keys,
  )

  non_rotating_secret_keys = [
    "PLATFORM_TOTP_ENCRYPTION_KEY",
  ]

  # Non-secret config parameters (SSM). Names owned by IaC; see decisions §7.
  # Removed vs the previous contract: PGHOST/PGPORT/PGDATABASE/PG_USER/PG_CA_CERT_PATH
  # (discrete PG path gone — app reads DATABASE_URL only) and S3_ENDPOINT (must never
  # be set; the AWS SDK derives the regional S3 endpoint, and a custom endpoint
  # breaks SigV4 presigning against real S3).
  config_parameter_keys = [
    "NODE_ENV",
    "UNITSYNC_ENV",
    "PORT",
    "LOG_LEVEL",
    "BASE_DOMAIN",
    "MULTI_SOCIETY_HOSTING",
    "DNS_PROVISIONING_ENABLED",
    "AWS_REGION",
    "WHATSAPP_PHONE_NUMBER_ID",
    "WHATSAPP_BUSINESS_ACCOUNT_ID",
    "WHATSAPP_PUBLIC_PHONE_E164",
    "WHATSAPP_TOKEN_CHECK_TIMEOUT_MS",
    "REDIS_HOST",
    "REDIS_PORT",
    "REDIS_TLS",
    "REDIS_CA_CERT_PATH",
    "MEDIA_BUCKET",
    "MEDIA_STORAGE_MODE",
    "BULK_UPLOAD_STORAGE_MODE",
    "BULK_UPLOAD_UPLOADS_BUCKET",
    "BULK_UPLOAD_REPORTS_BUCKET",
    "BULK_UPLOAD_WORKER_INTERVAL_MS",
    "BULK_UPLOAD_STALE_JOB_MINUTES",
    "EMAIL_DELIVERY_MODE",
    "EMAIL_PROVIDER",
    "EMAIL_FROM_ADDRESS",
    "EMAIL_TIMEOUT_MS",
    "EMAIL_DRY_RUN",
    "SMS_FALLBACK_ENABLED",
    "MSG91_DLT_TEMPLATE_ID",
    "MSG91_SENDER_ID",
    "SMS_PROVIDER_TIMEOUT_MS",
    "SENTRY_ENVIRONMENT",
    "SENTRY_TRACES_SAMPLE_RATE",
    "ENABLE_API_DOCS",
    "ENABLE_DEV_ROUTES",
    "DEV_ROUTES_ALLOWED_IPS",
    "PLATFORM_LEAD_OPERATOR_IDS",
  ]

  config_parameter_names = {
    for key in local.config_parameter_keys : key => "${local.config_parameter_prefix}/${key}"
  }

  # Values that infra knows at provision time. Everything else is seeded with a
  # placeholder and then owned out of band — every parameter uses
  # ignore_changes = [value] so operator/deploy updates never show as drift.
  # *_STORAGE_MODE default to "s3" (decision G3: they default to local disk in the
  # app, so the S3 mode must be set explicitly). DNS_PROVISIONING_ENABLED=false
  # (decision §2 — backend never touches Route 53).
  known_config_values = {
    NODE_ENV                 = "production"
    AWS_REGION               = var.aws_region
    MULTI_SOCIETY_HOSTING    = "1"
    DNS_PROVISIONING_ENABLED = "false"
    MEDIA_STORAGE_MODE       = "s3"
    BULK_UPLOAD_STORAGE_MODE = "s3"
  }

  config_placeholder = "managed-out-of-band"
}

# Runtime secret container. Values (the JSON blob keyed by runtime_secret_keys)
# are set manually or by a controlled deploy step and are never committed to IaC.
resource "aws_secretsmanager_secret" "runtime" {
  name        = local.runtime_secret_name
  description = "UnitSync backend runtime secrets (${var.env}). Keys owned by IaC; values set out of band."

  recovery_window_in_days = 7

  tags = merge(var.tags, {
    Name      = local.runtime_secret_full_name
    FullName  = local.runtime_secret_full_name
    Stack     = "app-config"
    Component = "backend-runtime"
    App       = "backend"
    DataClass = "restricted"
  })
}

# Non-secret config parameters. IaC owns the names/types; values are seeded
# (known ones with real values, the rest with a placeholder) and then owned out
# of band — ignore_changes prevents drift from operator/deploy updates.
resource "aws_ssm_parameter" "config" {
  for_each = local.config_parameter_names

  name        = each.value
  description = "UnitSync backend config ${each.key} (${var.env})."
  type        = "String"
  tier        = "Standard"
  value       = lookup(local.known_config_values, each.key, local.config_placeholder)

  tags = merge(var.tags, {
    Name      = each.value
    FullName  = each.value
    Stack     = "app-config"
    Component = "backend-config"
    App       = "backend"
  })

  lifecycle {
    ignore_changes = [value]
  }
}
