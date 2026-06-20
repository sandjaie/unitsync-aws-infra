include "root" {
  path   = find_in_parent_folders("root.hcl")
  expose = true
}

locals {
  env_config = read_terragrunt_config(find_in_parent_folders("env.hcl"))
}

dependency "certificates" {
  config_path = "../certificates"

  mock_outputs = {
    cac_certificate_arn   = "arn:aws:acm:us-east-1:000000000000:certificate/us-prod-cac-placeholder"
    admin_certificate_arn = "arn:aws:acm:us-east-1:000000000000:certificate/us-prod-admin-placeholder"
    docs_certificate_arn  = "arn:aws:acm:us-east-1:000000000000:certificate/us-prod-docs-placeholder"
  }
}

terraform {
  source = "${include.root.locals.module_source_prefix}/frontends${include.root.locals.module_source_suffix}"
}

inputs = merge(local.env_config.locals.common_inputs, {
  domain_name           = local.env_config.locals.domain_name
  cac_domain_name       = local.env_config.locals.cac_domain_name
  admin_domain_name     = local.env_config.locals.admin_domain_name
  docs_domain_name      = local.env_config.locals.docs_domain_name
  cac_certificate_arn   = dependency.certificates.outputs.cac_certificate_arn
  admin_certificate_arn = dependency.certificates.outputs.admin_certificate_arn
  docs_certificate_arn  = dependency.certificates.outputs.docs_certificate_arn
})
