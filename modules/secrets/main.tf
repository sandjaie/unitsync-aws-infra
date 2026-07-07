locals {
  runtime_secret_name      = "/${var.project_prefix}/${var.env_slug}/backend/runtime"
  config_parameter_prefix  = "/${var.project_prefix}/${var.env_slug}/backend/config"
  runtime_secret_full_name = "${var.name_prefix}-secrets-manager-backend-runtime-reg-01"

  # Always-on runtime secret keys (see docs/design/aws-staging-decisions.md §5/§6).
  # IaC owns only the NAMES of these keys; values are set out of band. The secret
  # itself is a single JSON blob in Secrets Manager keyed by these names.
  #
  # DATABASE_URL is intentionally NOT a key here (decision G1, §6): it is composed
  # by IaC from the postgres stack outputs into a dedicated secret and injected
  # into the ECS task the same way as REDIS_PASSWORD from the cache stack.
  base_runtime_secret_keys = [
    "WHATSAPP_APP_SECRET",
    "WHATSAPP_VERIFY_TOKEN",
    "WHATSAPP_ACCESS_TOKEN",
    "WHATSAPP_APP_ID",
    "WHATSAPP_BUSINESS_ACCOUNT_ID",
    "WHATSAPP_PHONE_NUMBER_ID",
    "PLATFORM_TOTP_ENCRYPTION_KEY",
    "INTERNAL_OPS_TOKEN",
  ]

  database_url_secret_name      = "/${var.project_prefix}/${var.env_slug}/backend/database-url"
  database_url_secret_full_name = "${var.name_prefix}-secrets-manager-backend-database-url-reg-01"
  compose_database_url          = trimspace(var.database_endpoint) != "" && trimspace(var.database_password_secret_arn) != ""

  # Conditional keys — only present when the feature is enabled in staging. All
  # default off (see variables), matching the minimal staging boot set: MSG91
  # (SMS fallback) and Sentry are off until that feature is turned on. Expo is
  # the most likely to flip on first (unitsync-guard-android runs in staging
  # mode).
  #
  # REDIS_PASSWORD is intentionally NOT a key here: ElastiCache AUTH is always
  # enabled (modules/redis sets auth_token unconditionally), and the value is
  # injected straight into the ECS task from the cache stack's own auth-token
  # secret (modules/ecs-service, redis_auth_token_secret_arn) — it is not part
  # of this runtime secret blob.
  sms_secret_keys                   = var.enable_sms ? ["MSG91_AUTH_KEY"] : []
  sentry_secret_keys                = var.enable_sentry ? ["SENTRY_BACKEND_DSN"] : []
  whatsapp_registration_secret_keys = var.enable_whatsapp_registration ? ["WHATSAPP_REGISTRATION_PIN"] : []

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
    local.sms_secret_keys,
    local.sentry_secret_keys,
    local.whatsapp_registration_secret_keys,
    local.voice_ivr_secret_keys,
    local.expo_secret_keys,
    local.email_provider_secret_keys,
  )

  non_rotating_secret_keys = [
    "PLATFORM_TOTP_ENCRYPTION_KEY",
  ]

  # Non-secret config parameters (SSM). Names owned by IaC. See decisions §7
  # for the full four-tier rule (secret / generated-container-env / SSM /
  # omitted) and the per-key rationale below — this local only carries Tier 3
  # (SSM: non-derivable, always-needed values). After moving API_PUBLIC_BASE_URL
  # and PLATFORM_ADMIN_ORIGIN to Tier 2 (they're env.hcl-derived, exactly like
  # BASE_DOMAIN — no reason for them to differ), Tier 3 now holds only values
  # that are genuinely external and cannot be known by Terraform at all.
  #
  # NOT included here (see decisions §7 for the full explanation of each):
  #   - Tier 2 (generated container env, ecs-service's own dependency inputs,
  #     never duplicated into SSM — enforced by a `check` block in
  #     modules/ecs-service): NODE_ENV, UNITSYNC_ENV, AWS_REGION, BASE_DOMAIN,
  #     API_PUBLIC_BASE_URL, PLATFORM_ADMIN_ORIGIN, MULTI_SOCIETY_HOSTING,
  #     DNS_PROVISIONING_ENABLED, PG_CA_CERT_PATH, REDIS_HOST, REDIS_PORT,
  #     REDIS_TLS, REDIS_CA_CERT_PATH, MEDIA_BUCKET, BULK_UPLOAD_UPLOADS_BUCKET,
  #     BULK_UPLOAD_REPORTS_BUCKET.
  #   - Tier 4 (omitted entirely — not derivable, but a placeholder value
  #     would defeat a safe app-side fallback): CAC_BASE_URL (dead code, no
  #     reader), COMMUNITY_ADMIN_ORIGIN (core-confirmed: the localhost fallback
  #     is never used once BASE_DOMAIN is set — the tenant regex handles CORS),
  #     CAC_DEEP_LINK_BASE (not needed yet; its fallback is the prod apex
  #     domain, unsafe for staging), PREAPPROVAL_PASS_PUBLIC_BASE_URL
  #     (core-confirmed: falls back to API_PUBLIC_BASE_URL, safe to leave
  #     absent — do not set a placeholder or a mirrored value).
  #   - App defaults are correct, leave unset: LOG_LEVEL, PORT,
  #     WHATSAPP_TOKEN_CHECK_TIMEOUT_MS, EMAIL_*, SMS_*, MSG91_DLT_TEMPLATE_ID,
  #     MSG91_SENDER_ID, BULK_UPLOAD_WORKER_INTERVAL_MS,
  #     BULK_UPLOAD_STALE_JOB_MINUTES, SENTRY_ENVIRONMENT,
  #     SENTRY_TRACES_SAMPLE_RATE, PLATFORM_LEAD_OPERATOR_IDS.
  #   - Must-not-be-set / unread by code: ENABLE_API_DOCS, ENABLE_DEV_ROUTES,
  #     DEV_ROUTES_ALLOWED_IPS (core §14.8 — absent = off, the safe state),
  #     MEDIA_STORAGE_MODE (no reader), *_STORAGE_MODE (app defaults to S3 —
  #     decision G3), S3_ENDPOINT (breaks SigV4 presigning), discrete
  #     PGHOST/PGPORT/PGDATABASE/PG_USER (app reads DATABASE_URL only — G1).
  config_parameter_keys = [
    # WhatsApp per-env identifier (non-secret, Meta-assigned — not derivable).
    # WHATSAPP_PHONE_NUMBER_ID and WHATSAPP_BUSINESS_ACCOUNT_ID live in the
    # runtime secret JSON (imported from staging ops); WHATSAPP_APP_ID too.
    "WHATSAPP_PUBLIC_PHONE_E164",
  ]

  config_parameter_names = {
    for key in local.config_parameter_keys : key => "${local.config_parameter_prefix}/${key}"
  }

  # No config_parameter_keys currently have a Terraform-known value — all three
  # are genuinely external (Meta-assigned) and always seed as the placeholder
  # below until an operator sets them.
  known_config_values = {}

  config_placeholder = "managed-out-of-band"
}

data "aws_secretsmanager_secret_version" "database_password" {
  count = local.compose_database_url ? 1 : 0

  secret_id = var.database_password_secret_arn
}

locals {
  database_password = local.compose_database_url ? jsondecode(data.aws_secretsmanager_secret_version.database_password[0].secret_string).password : null
  database_url = local.compose_database_url ? format(
    "postgres://%s:%s@%s:%d/%s?uselibpqcompat=true&sslmode=require",
    var.database_username,
    urlencode(local.database_password),
    var.database_endpoint,
    var.database_port,
    var.database_name,
  ) : null
}

# IaC-composed DATABASE_URL (decision G1, §6). Same injection pattern as
# REDIS_PASSWORD: postgres stack outputs → dedicated secret → ECS task env.
resource "aws_secretsmanager_secret" "database_url" {
  count = local.compose_database_url ? 1 : 0

  name        = local.database_url_secret_name
  description = "UnitSync backend DATABASE_URL (${var.env}), composed from postgres stack outputs."

  recovery_window_in_days = 7

  tags = merge(var.tags, {
    Name      = local.database_url_secret_full_name
    FullName  = local.database_url_secret_full_name
    Stack     = "app-config"
    Component = "backend-database-url"
    App       = "backend"
    DataClass = "restricted"
  })
}

resource "aws_secretsmanager_secret_version" "database_url" {
  count = local.compose_database_url ? 1 : 0

  secret_id     = aws_secretsmanager_secret.database_url[0].id
  secret_string = local.database_url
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
