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
    docs_certificate_arn = "arn:aws:acm:us-east-1:000000000000:certificate/us-prod-docs-placeholder"
  }
}

terraform {
  source = "${include.root.locals.module_source_prefix}/frontend-docs${include.root.locals.module_source_suffix}"
}

inputs = merge(local.env_config.locals.common_inputs, {
  docs_domain_name       = local.env_config.locals.docs_domain_name
  docs_certificate_arn   = dependency.certificates.outputs.docs_certificate_arn
  route53_hosted_zone_id = local.env_config.locals.route53_hosted_zone_id
  shared_dns_aws_profile = local.env_config.locals.shared_dns_aws_profile
})
