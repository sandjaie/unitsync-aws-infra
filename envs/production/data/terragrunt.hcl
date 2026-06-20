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
    vpc_id             = "us-prod-ap-south-1-vpc-main-reg-01"
    private_subnet_ids = ["us-prod-ap-south-1-subnet-private-data-a-01", "us-prod-ap-south-1-subnet-private-data-b-01"]
    database_sg_id     = "us-prod-ap-south-1-sec-grp-rds-postgres-reg-01"
    redis_sg_id        = "us-prod-ap-south-1-sec-grp-cache-core-reg-01"
    backend_sg_id      = "us-prod-ap-south-1-sec-grp-ecs-backend-reg-01"
  }
}

terraform {
  source = "${include.root.locals.module_source_prefix}/data${include.root.locals.module_source_suffix}"
}

inputs = merge(local.env_config.locals.common_inputs, {
  vpc_id             = dependency.network.outputs.vpc_id
  private_subnet_ids = dependency.network.outputs.private_subnet_ids
  database_sg_id     = dependency.network.outputs.database_sg_id
  redis_sg_id        = dependency.network.outputs.redis_sg_id
})
