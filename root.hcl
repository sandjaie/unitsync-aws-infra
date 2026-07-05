terraform_binary = "tofu"

locals {
  repo_name  = "unitsync-aws-infra"
  project    = "us"
  aws_region = "ap-south-1"

  env_config = read_terragrunt_config(find_in_parent_folders("env.hcl"))
  env        = local.env_config.locals.env
  env_slug   = local.env_config.locals.env_slug

  project_name = "UnitSync"
  name_prefix  = "${local.project}-${local.env_slug}-${local.aws_region}"

  state_bucket = local.env_config.locals.state_bucket_name
  state_key    = "${replace(path_relative_to_include(), "envs/", "")}/tofu.tfstate"

  module_ref                = get_env("INFRA_MODULE_REF", local.env_config.locals.module_ref)
  use_local_modules_default = local.env_config.locals.use_local_modules_default
  use_local_modules         = lower(get_env("INFRA_LOCAL_MODULES", tostring(local.use_local_modules_default))) == "true"

  # Local stacks copy the full working tree so wrapper paths such as
  # ${path.module}/../../modules/* resolve inside the Terragrunt cache, including
  # new uncommitted wrapper/module files during development.
  module_source_prefix = local.use_local_modules ? "${get_repo_root()}//wrappers" : "git::https://github.com/sandjaie/unitsync-aws-infra.git//wrappers"
  module_source_suffix = local.use_local_modules ? "" : "?ref=${local.module_ref}"

  common_tags = merge(
    {
      Project     = local.project
      ProjectName = local.project_name
      Env         = local.env_slug
      Environment = local.env
      Region      = local.aws_region
      NamePrefix  = local.name_prefix
      ManagedBy   = "opentofu"
      Repo        = local.repo_name
    },
    local.env_config.locals.extra_tags,
  )
}

remote_state {
  backend = "s3"

  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }

  config = {
    bucket       = local.state_bucket
    key          = local.state_key
    region       = local.aws_region
    encrypt      = true
    use_lockfile = true
  }
}

generate "versions" {
  path      = "versions.tf"
  if_exists = "overwrite"
  contents  = <<EOF
terraform {
  required_version = ">= 1.12.0, < 1.13.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    null = {
      source  = "hashicorp/null"
      version = "~> 3.2"
    }
  }
}
EOF
}

generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<EOF
provider "aws" {
  region = "${local.aws_region}"

  default_tags {
    tags = ${jsonencode(local.common_tags)}
  }
}
EOF
}
