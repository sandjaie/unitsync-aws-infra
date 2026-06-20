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
    ecs_cluster_name = "us-prod-ap-south-1-ecs-cluster-main-reg-01"
    ecs_service_name = "us-prod-ap-south-1-ecs-service-backend-api-reg-01"
    alb_arn_suffix   = "app/us-prod-api-alb-01/0000000000000000"
  }
}

terraform {
  source = "${include.root.locals.module_source_prefix}/observability${include.root.locals.module_source_suffix}"
}

inputs = merge(local.env_config.locals.common_inputs, {
  ecs_cluster_name = dependency.compute.outputs.ecs_cluster_name
  ecs_service_name = dependency.compute.outputs.ecs_service_name
  alb_arn_suffix   = dependency.compute.outputs.alb_arn_suffix
})
