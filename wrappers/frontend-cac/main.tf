module "cac_spa" {
  source = "${path.module}/../../modules/cdn-spa"

  env             = var.env
  env_slug        = var.env_slug
  aws_region      = var.aws_region
  project_prefix  = var.project_prefix
  project_name    = var.project_name
  name_prefix     = var.name_prefix
  tags            = var.tags
  app_name        = "cac"
  domain_name     = var.cac_domain_name
  certificate_arn = var.cac_certificate_arn
}

module "cac_dns_record" {
  count  = var.manage_cac_dns_record ? 1 : 0
  source = "${path.module}/../../modules/dns-alias-record"

  providers = {
    aws = aws.shared_dns
  }

  hosted_zone_id         = var.route53_hosted_zone_id
  record_name            = var.cac_domain_name
  alias_dns_name         = module.cac_spa.cloudfront_domain_name
  alias_zone_id          = module.cac_spa.cloudfront_hosted_zone_id
  evaluate_target_health = false
}
