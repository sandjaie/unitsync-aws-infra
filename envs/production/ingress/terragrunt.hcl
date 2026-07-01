include "root" {
  path   = find_in_parent_folders("root.hcl")
  expose = true
}

locals {
  env_config = read_terragrunt_config(find_in_parent_folders("env.hcl"))
}

dependency "network" {
  config_path = "../network"

  mock_outputs = {
    vpc_id            = "us-prod-ap-south-1-vpc-main-reg-01"
    public_subnet_ids = ["us-prod-ap-south-1-subnet-public-a-01", "us-prod-ap-south-1-subnet-public-b-01"]
    alb_sg_id         = "us-prod-ap-south-1-sec-grp-alb-public-reg-01"
  }
}

dependency "certificates" {
  config_path = "../certificates"

  mock_outputs = {
    api_certificate_arn = "arn:aws:acm:ap-south-1:000000000000:certificate/us-prod-api-placeholder"
  }
}

terraform {
  source = "${include.root.locals.module_source_prefix}/ingress${include.root.locals.module_source_suffix}"
}

inputs = merge(local.env_config.locals.common_inputs, {
  api_domain_name        = local.env_config.locals.api_domain_name
  api_certificate_arn    = dependency.certificates.outputs.api_certificate_arn
  vpc_id                 = dependency.network.outputs.vpc_id
  public_subnet_ids      = dependency.network.outputs.public_subnet_ids
  alb_sg_id              = dependency.network.outputs.alb_sg_id
  route53_hosted_zone_id = local.env_config.locals.route53_hosted_zone_id
  shared_dns_aws_profile = local.env_config.locals.shared_dns_aws_profile
})
