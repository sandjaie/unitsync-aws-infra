module "cac_spa" {
  source = "../../modules/cdn-spa"

  env            = var.env
  env_slug       = var.env_slug
  aws_region     = var.aws_region
  project_prefix = var.project_prefix
  project_name   = var.project_name
  name_prefix    = var.name_prefix
  tags           = var.tags
  app_name       = "cac"
  domain_name    = var.cac_domain_name
}

module "admin_spa" {
  source = "../../modules/cdn-spa"

  env            = var.env
  env_slug       = var.env_slug
  aws_region     = var.aws_region
  project_prefix = var.project_prefix
  project_name   = var.project_name
  name_prefix    = var.name_prefix
  tags           = var.tags
  app_name       = "platform-admin"
  domain_name    = var.admin_domain_name
}

module "dns" {
  source = "../../modules/dns"

  env               = var.env
  env_slug          = var.env_slug
  aws_region        = var.aws_region
  project_prefix    = var.project_prefix
  project_name      = var.project_name
  name_prefix       = var.name_prefix
  tags              = var.tags
  domain_name       = var.domain_name
  api_domain_name   = var.api_domain_name
  cac_domain_name   = var.cac_domain_name
  admin_domain_name = var.admin_domain_name
  alb_dns_name      = var.alb_dns_name
  alb_zone_id       = var.alb_zone_id
  cac_cf_domain     = module.cac_spa.cloudfront_domain_name
  admin_cf_domain   = module.admin_spa.cloudfront_domain_name
}
