module "ecs_service" {
  source = "${path.module}/../../modules/ecs-service"

  env                     = var.env
  env_slug                = var.env_slug
  aws_region              = var.aws_region
  project_prefix          = var.project_prefix
  project_name            = var.project_name
  name_prefix             = var.name_prefix
  tags                    = var.tags
  vpc_id                  = var.vpc_id
  backend_subnet_ids      = var.backend_subnet_ids
  assign_public_ip        = var.fargate_assign_public_ip
  security_group_id       = var.backend_sg_id
  target_group_arn        = var.target_group_arn
  repository_url          = var.repository_url
  queue_url               = var.queue_url
  queue_arn               = var.queue_arn
  runtime_secret_name     = var.runtime_secret_name
  config_parameter_prefix = var.config_parameter_prefix
  database_endpoint       = var.database_endpoint
  redis_endpoint          = var.redis_endpoint
  media_bucket_name       = var.media_bucket_name
  uploads_bucket_name     = var.uploads_bucket_name
  reports_bucket_name     = var.reports_bucket_name
}
