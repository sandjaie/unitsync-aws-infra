include "root" {
  path   = find_in_parent_folders("root.hcl")
  expose = true
}

locals {
  env_config = read_terragrunt_config(find_in_parent_folders("env.hcl"))
}

terraform {
  source = "${include.root.locals.module_source_prefix}/dns-zone${include.root.locals.module_source_suffix}"
}

inputs = merge(local.env_config.locals.common_inputs, {
  route53_zone_name    = local.env_config.locals.route53_zone_name
  route53_zone_comment = local.env_config.locals.route53_zone_comment
})
