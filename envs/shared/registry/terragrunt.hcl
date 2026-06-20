include "root" {
  path   = find_in_parent_folders("root.hcl")
  expose = true
}

locals {
  env_config = read_terragrunt_config(find_in_parent_folders("env.hcl"))
}

terraform {
  source = "${include.root.locals.module_source_prefix}/registry${include.root.locals.module_source_suffix}"
}

inputs = merge(local.env_config.locals.common_inputs, {
  pull_account_ids = local.env_config.locals.ecr_pull_account_ids
})
