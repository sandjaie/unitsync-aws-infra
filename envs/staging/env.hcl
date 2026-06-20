locals {
  env        = "staging"
  env_slug   = "stg"
  module_ref = "infra-v0.1.0"
  aws_region = "ap-south-1"

  project_prefix    = "us"
  project_name      = "UnitSync"
  name_prefix       = "${local.project_prefix}-${local.env_slug}-${local.aws_region}"
  state_bucket_name = "${local.project_prefix}-tfstate-${local.env_slug}-${local.aws_region}-reg-01"

  # Staging is the first apply target while modules are being built locally.
  use_local_modules_default = true

  domain_name       = "stg.unitsync.one"
  api_domain_name   = "api.stg.unitsync.one"
  cac_domain_name   = "cac.stg.unitsync.one"
  admin_domain_name = "platform.stg.unitsync.one"

  network_cidr = "10.10.0.0/16"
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
