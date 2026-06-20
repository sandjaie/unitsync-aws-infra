include "root" {
  path   = find_in_parent_folders("root.hcl")
  expose = true
}

locals {
  env_config = read_terragrunt_config(find_in_parent_folders("env.hcl"))
}

terraform {
  source = "${include.root.locals.module_source_prefix}/certificates${include.root.locals.module_source_suffix}"
}

inputs = merge(local.env_config.locals.common_inputs, {
  api_domain_name               = local.env_config.locals.api_domain_name
  cac_domain_name               = local.env_config.locals.cac_domain_name
  admin_domain_name             = local.env_config.locals.admin_domain_name
  docs_domain_name              = local.env_config.locals.docs_domain_name
  alb_certificate_region        = local.env_config.locals.alb_certificate_region
  cloudfront_certificate_region = local.env_config.locals.cloudfront_certificate_region
})
