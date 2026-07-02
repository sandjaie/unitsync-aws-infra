module "github_oidc_role" {
  source = "${path.module}/../../modules/github-oidc-role"

  env                    = var.env
  env_slug               = var.env_slug
  aws_region             = var.aws_region
  project_prefix         = var.project_prefix
  project_name           = var.project_name
  name_prefix            = var.name_prefix
  tags                   = var.tags
  github_org             = var.github_org
  github_repo            = var.github_repo
  github_environment     = var.github_environment
  role_name              = var.role_name
  managed_policy_arns    = var.managed_policy_arns
  github_oidc_thumbprint = var.github_oidc_thumbprint
}
