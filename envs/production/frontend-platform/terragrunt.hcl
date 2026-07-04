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
    admin_certificate_arn = "arn:aws:acm:us-east-1:000000000000:certificate/us-prod-admin-placeholder"
  }
}

terraform {
  source = "${include.root.locals.module_source_prefix}/frontend-platform${include.root.locals.module_source_suffix}"
}

inputs = merge(local.env_config.locals.common_inputs, {
  admin_domain_name      = local.env_config.locals.admin_domain_name
  admin_certificate_arn  = dependency.certificates.outputs.admin_certificate_arn
  route53_hosted_zone_id = local.env_config.locals.route53_hosted_zone_id
  shared_dns_aws_profile = local.env_config.locals.shared_dns_aws_profile
})
