module "ecr" {
  source = "../../modules/ecr"

  env            = var.env
  env_slug       = var.env_slug
  aws_region     = var.aws_region
  project_prefix = var.project_prefix
  project_name   = var.project_name
  name_prefix    = var.name_prefix
  tags           = var.tags
}

module "sqs" {
  source = "../../modules/sqs"

  env            = var.env
  env_slug       = var.env_slug
  aws_region     = var.aws_region
  project_prefix = var.project_prefix
  project_name   = var.project_name
  name_prefix    = var.name_prefix
  tags           = var.tags
}

module "secrets" {
  source = "../../modules/secrets"

  env            = var.env
  env_slug       = var.env_slug
  aws_region     = var.aws_region
  project_prefix = var.project_prefix
  project_name   = var.project_name
  name_prefix    = var.name_prefix
  tags           = var.tags
}

module "alb" {
  source = "../../modules/alb"

  env               = var.env
  env_slug          = var.env_slug
  aws_region        = var.aws_region
  project_prefix    = var.project_prefix
  project_name      = var.project_name
  name_prefix       = var.name_prefix
  tags              = var.tags
  api_domain_name   = var.api_domain_name
  vpc_id            = var.vpc_id
  public_subnet_ids = var.public_subnet_ids
  security_group_id = var.alb_sg_id
}

module "ecs_service" {
  source = "../../modules/ecs-service"

  env                = var.env
  env_slug           = var.env_slug
  aws_region         = var.aws_region
  project_prefix     = var.project_prefix
  project_name       = var.project_name
  name_prefix        = var.name_prefix
  tags               = var.tags
  vpc_id             = var.vpc_id
  private_subnet_ids = var.private_subnet_ids
  security_group_id  = var.backend_sg_id
  target_group_arn   = module.alb.target_group_arn
  repository_url     = module.ecr.repository_url
  queue_url          = module.sqs.queue_url
  database_endpoint  = var.database_endpoint
  redis_endpoint     = var.redis_endpoint
}
