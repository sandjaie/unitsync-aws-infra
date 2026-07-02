locals {
  frontend_bucket_object_arns = var.enable_frontend_deploy ? flatten([
    for bucket in var.frontend_bucket_names : [
      "arn:aws:s3:::${bucket}",
      "arn:aws:s3:::${bucket}/*",
    ]
  ]) : []

  backend_task_definition_arn_pattern = "arn:aws:ecs:${var.aws_region}:${data.aws_caller_identity.current.account_id}:task-definition/${var.backend_task_family}:*"
  flyway_task_definition_arn_pattern  = "arn:aws:ecs:${var.aws_region}:${data.aws_caller_identity.current.account_id}:task-definition/${var.flyway_task_family}:*"
}

data "aws_caller_identity" "current" {}

module "github_oidc_app_deploy" {
  source = "${path.module}/../../modules/github-oidc-app-deploy"

  env            = var.env
  env_slug       = var.env_slug
  aws_region     = var.aws_region
  project_prefix = var.project_prefix
  project_name   = var.project_name
  name_prefix    = var.name_prefix
  tags           = var.tags

  github_org         = var.github_org
  github_repo        = var.github_repo
  github_environment = var.github_environment
  role_name          = var.role_name

  ecr_repository_arns                 = var.ecr_repository_arns
  ecs_cluster_arn                     = var.ecs_cluster_arn
  ecs_service_arn                     = var.ecs_service_arn
  backend_task_definition_arn_pattern = local.backend_task_definition_arn_pattern
  flyway_task_definition_arn_pattern  = local.flyway_task_definition_arn_pattern
  ecs_execution_role_arn              = var.ecs_execution_role_arn
  ecs_task_role_arn                   = var.ecs_task_role_arn
  enable_frontend_deploy              = var.enable_frontend_deploy
  frontend_bucket_object_arns         = local.frontend_bucket_object_arns
  cloudfront_distribution_arns        = var.enable_frontend_deploy ? var.cloudfront_distribution_arns : []
  backend_log_group_arn               = var.backend_log_group_arn
}
