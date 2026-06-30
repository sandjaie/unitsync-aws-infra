include "root" {
  path   = find_in_parent_folders("root.hcl")
  expose = true
}

locals {
  env_config = read_terragrunt_config(find_in_parent_folders("env.hcl"))
}

dependency "backend_service" {
  config_path = "../backend-service"

  mock_outputs = {
    ecs_cluster_name = "us-prod-ap-south-1-ecs-cluster-main-reg-01"
    ecs_service_name = "us-prod-ap-south-1-ecs-service-backend-api-reg-01"
  }
}

dependency "ingress" {
  config_path = "../ingress"

  mock_outputs = {
    alb_arn_suffix          = "app/us-prod-api-alb-01/0000000000000000"
    target_group_arn_suffix = "targetgroup/us-prod-api-tg-01/0000000000000000"
  }
}

terraform {
  source = "${include.root.locals.module_source_prefix}/observability${include.root.locals.module_source_suffix}"
}

inputs = merge(local.env_config.locals.common_inputs, {
  ecs_cluster_name        = dependency.backend_service.outputs.ecs_cluster_name
  ecs_service_name        = dependency.backend_service.outputs.ecs_service_name
  alb_arn_suffix          = dependency.ingress.outputs.alb_arn_suffix
  target_group_arn_suffix = dependency.ingress.outputs.target_group_arn_suffix
})
