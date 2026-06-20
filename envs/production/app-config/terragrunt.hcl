include "root" {
  path   = find_in_parent_folders("root.hcl")
  expose = true
}

locals {
  env_config = read_terragrunt_config(find_in_parent_folders("env.hcl"))
}

terraform {
  source = "${include.root.locals.module_source_prefix}/app-config${include.root.locals.module_source_suffix}"
}

inputs = local.env_config.locals.common_inputs
