module "alb" {
  source = "${path.module}/../../modules/alb"

  env               = var.env
  env_slug          = var.env_slug
  aws_region        = var.aws_region
  project_prefix    = var.project_prefix
  project_name      = var.project_name
  name_prefix       = var.name_prefix
  tags              = var.tags
  api_domain_name   = var.api_domain_name
  certificate_arn   = var.api_certificate_arn
  vpc_id            = var.vpc_id
  public_subnet_ids = var.public_subnet_ids
  security_group_id = var.alb_sg_id
}
