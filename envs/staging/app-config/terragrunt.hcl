include "root" {
  path   = find_in_parent_folders("root.hcl")
  expose = true
}

locals {
  env_config = read_terragrunt_config(find_in_parent_folders("env.hcl"))
}

dependency "postgres" {
  config_path = "../postgres"

  mock_outputs = {
    database_endpoint            = "us-stg-ap-south-1-rds-postgres-core-reg-01.placeholder.local"
    database_password_secret_arn = "arn:aws:secretsmanager:ap-south-1:333333333333:secret:rds!cluster-stg-AbCdEf"
  }
}

terraform {
  source = "${include.root.locals.module_source_prefix}/app-config${include.root.locals.module_source_suffix}"
}

inputs = merge(local.env_config.locals.common_inputs, {
  base_domain                  = local.env_config.locals.domain_name
  api_public_base_url          = "https://${local.env_config.locals.api_domain_name}"
  platform_admin_origin        = "https://${local.env_config.locals.admin_domain_name}"
  database_endpoint            = dependency.postgres.outputs.database_endpoint
  database_password_secret_arn = dependency.postgres.outputs.database_password_secret_arn
})
