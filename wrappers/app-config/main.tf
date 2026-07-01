module "secrets" {
  source = "${path.module}/../../modules/secrets"

  env            = var.env
  env_slug       = var.env_slug
  aws_region     = var.aws_region
  project_prefix = var.project_prefix
  project_name   = var.project_name
  name_prefix    = var.name_prefix
  tags           = var.tags

  base_domain           = var.base_domain
  api_public_base_url   = var.api_public_base_url
  platform_admin_origin = var.platform_admin_origin

  enable_sms                   = var.enable_sms
  enable_sentry                = var.enable_sentry
  enable_whatsapp_registration = var.enable_whatsapp_registration
  enable_voice_ivr             = var.enable_voice_ivr
  enable_expo                  = var.enable_expo
  enable_email_provider_key    = var.enable_email_provider_key
  email_provider_key_name      = var.email_provider_key_name
}
