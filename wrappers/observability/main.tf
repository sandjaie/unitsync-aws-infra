module "observability" {
  source = "${path.module}/../../modules/observability"

  env                     = var.env
  env_slug                = var.env_slug
  aws_region              = var.aws_region
  project_prefix          = var.project_prefix
  project_name            = var.project_name
  name_prefix             = var.name_prefix
  tags                    = var.tags
  ecs_cluster_name        = var.ecs_cluster_name
  ecs_service_name        = var.ecs_service_name
  alb_arn_suffix          = var.alb_arn_suffix
  target_group_arn_suffix = var.target_group_arn_suffix
}
