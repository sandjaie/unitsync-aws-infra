locals {
  env        = "shared"
  env_slug   = "shared"
  module_ref = "infra-v0.1.0"
  aws_region = "ap-south-1"

  project_prefix    = "us"
  project_name      = "UnitSync"
  name_prefix       = "${local.project_prefix}-${local.env_slug}-${local.aws_region}"
  state_bucket_name = "${local.project_prefix}-tfstate-${local.env_slug}-${local.aws_region}-reg-01"

  # Shared infrastructure is applied before workload environments while modules
  # are being built locally.
  use_local_modules_default = true

  extra_tags = {
    Environment = local.env
  }

  # Fill these after AWS account IDs exist. The shared ECR repository policy
  # should allow staging and production ECS task execution roles/accounts to pull.
  ecr_pull_account_ids = []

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
