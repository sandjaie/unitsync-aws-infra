module "artifacts" {
  source = "${path.module}/../../modules/artifacts"

  env                               = var.env
  env_slug                          = var.env_slug
  aws_region                        = var.aws_region
  project_prefix                    = var.project_prefix
  project_name                      = var.project_name
  name_prefix                       = var.name_prefix
  tags                              = var.tags
  build_account_ids                 = var.build_account_ids
  deploy_account_ids                = var.deploy_account_ids
  frontend_artifact_expiration_days = var.frontend_artifact_expiration_days
}
