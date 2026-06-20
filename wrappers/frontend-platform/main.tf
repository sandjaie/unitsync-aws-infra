module "admin_spa" {
  source = "${path.module}/../../modules/cdn-spa"

  env             = var.env
  env_slug        = var.env_slug
  aws_region      = var.aws_region
  project_prefix  = var.project_prefix
  project_name    = var.project_name
  name_prefix     = var.name_prefix
  tags            = var.tags
  app_name        = "platform-admin"
  domain_name     = var.admin_domain_name
  certificate_arn = var.admin_certificate_arn
}
