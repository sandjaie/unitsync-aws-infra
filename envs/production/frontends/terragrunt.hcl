include "root" {
  path   = find_in_parent_folders("root.hcl")
  expose = true
}

locals {
  env_config = read_terragrunt_config(find_in_parent_folders("env.hcl"))
}

dependency "compute" {
  config_path = "../compute"

  mock_outputs = {
    alb_dns_name = "us-prod-api-alb-01.placeholder.local"
    alb_zone_id  = "ZPRODAPIALB01"
  }
}

terraform {
  source = "${include.root.locals.module_source_prefix}/frontends${include.root.locals.module_source_suffix}"
}

inputs = merge(local.env_config.locals.common_inputs, {
  domain_name       = local.env_config.locals.domain_name
  cac_domain_name   = local.env_config.locals.cac_domain_name
  admin_domain_name = local.env_config.locals.admin_domain_name
  api_domain_name   = local.env_config.locals.api_domain_name
  alb_dns_name      = dependency.compute.outputs.alb_dns_name
  alb_zone_id       = dependency.compute.outputs.alb_zone_id
})
