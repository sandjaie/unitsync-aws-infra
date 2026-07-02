include "root" {
  path   = find_in_parent_folders("root.hcl")
  expose = true
}

locals {
  env_config = read_terragrunt_config(find_in_parent_folders("env.hcl"))
}

terraform {
  source = "${include.root.locals.module_source_prefix}/github-oidc${include.root.locals.module_source_suffix}"
}

inputs = merge(local.env_config.locals.common_inputs, {
  github_org         = "sandjaie"
  github_repo        = "unitsync-aws-infra"
  github_environment = "production"
  role_name          = "${local.env_config.locals.name_prefix}-iam-role-github-actions-cicd-reg-01"
})
