module "rds" {
  source = "${path.module}/../../modules/rds"

  env                = var.env
  env_slug           = var.env_slug
  aws_region         = var.aws_region
  project_prefix     = var.project_prefix
  project_name       = var.project_name
  name_prefix        = var.name_prefix
  tags               = var.tags
  vpc_id             = var.vpc_id
  private_subnet_ids = var.private_subnet_ids
  security_group_id  = var.database_sg_id
  engine_version     = var.engine_version
}
