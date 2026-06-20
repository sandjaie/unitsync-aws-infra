include "root" {
  path   = find_in_parent_folders("root.hcl")
  expose = true
}

locals {
  env_config = read_terragrunt_config(find_in_parent_folders("env.hcl"))
}

terraform {
  source = "${include.root.locals.module_source_prefix}/network${include.root.locals.module_source_suffix}"
}

inputs = merge(local.env_config.locals.common_inputs, {
  cidr_block            = local.env_config.locals.network_cidr
  az_count              = local.env_config.locals.az_count
  fargate_subnet_tier   = local.env_config.locals.fargate_subnet_tier
  enable_nat_gateway    = local.env_config.locals.enable_nat_gateway
  enable_vpc_endpoints  = local.env_config.locals.enable_vpc_endpoints
  vpc_endpoint_services = local.env_config.locals.vpc_endpoint_services
})
