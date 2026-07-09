include "root" {
  path   = find_in_parent_folders("root.hcl")
  expose = true
}

locals {
  env_config = read_terragrunt_config(find_in_parent_folders("env.hcl"))
}

terraform {
  source = "${include.root.locals.module_source_prefix}/artifacts${include.root.locals.module_source_suffix}"
}

inputs = merge(local.env_config.locals.common_inputs, {
  build_account_ids  = local.env_config.locals.artifacts_build_account_ids
  deploy_account_ids = local.env_config.locals.artifacts_deploy_account_ids
})
