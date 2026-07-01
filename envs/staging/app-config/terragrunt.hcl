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

inputs = merge(local.env_config.locals.common_inputs, {
  base_domain           = local.env_config.locals.domain_name
  api_public_base_url   = "https://${local.env_config.locals.api_domain_name}"
  platform_admin_origin = "https://${local.env_config.locals.admin_domain_name}"
})
