locals {
  env        = "production"
  env_slug   = "prod"
  module_ref = "infra-v0.1.0"
  aws_region = "ap-south-1"

  project_prefix    = "us"
  project_name      = "UnitSync"
  name_prefix       = "${local.project_prefix}-${local.env_slug}-${local.aws_region}"
  state_bucket_name = "${local.project_prefix}-tfstate-${local.env_slug}-${local.aws_region}-reg-01"

  # Production should use immutable git tags. Do not apply production until this is intentionally promoted.
  use_local_modules_default = false

  domain_name       = "unitsync.one"
  api_domain_name   = "api.unitsync.one"
  cac_domain_name   = "cac.unitsync.one"
  admin_domain_name = "platform.unitsync.one"

  network_cidr = "10.20.0.0/16"
  az_count     = 2

  extra_tags = {
    Environment = local.env
  }

  common_inputs = {
    env            = local.env
    env_slug       = local.env_slug
    aws_region     = local.aws_region
    project_prefix = local.project_prefix
    project_name   = local.project_name
    name_prefix    = local.name_prefix
    tags           = local.extra_tags
  }
}
