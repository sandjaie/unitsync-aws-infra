module "secrets" {
  source = "${path.module}/../../modules/secrets"

  env            = var.env
  env_slug       = var.env_slug
  aws_region     = var.aws_region
  project_prefix = var.project_prefix
  project_name   = var.project_name
  name_prefix    = var.name_prefix
  tags           = var.tags

  enable_voice_ivr          = var.enable_voice_ivr
  enable_expo               = var.enable_expo
  enable_email_provider_key = var.enable_email_provider_key
  email_provider_key_name   = var.email_provider_key_name
}
