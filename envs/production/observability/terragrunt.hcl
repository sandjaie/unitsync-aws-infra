include "root" {
  path   = find_in_parent_folders("root.hcl")
  expose = true
}

locals {
  env_config = read_terragrunt_config(find_in_parent_folders("env.hcl"))
}

dependency "ingress" {
  config_path = "../ingress"

  mock_outputs = {
    alb_arn_suffix = "app/us-prod-api-alb-01/0000000000000000"
  }
}

terraform {
  source = "${include.root.locals.module_source_prefix}/observability${include.root.locals.module_source_suffix}"
}

inputs = merge(local.env_config.locals.common_inputs, {
  alb_arn_suffix = dependency.ingress.outputs.alb_arn_suffix
})
