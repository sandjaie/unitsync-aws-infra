module "certificates" {
  source = "${path.module}/../../modules/certificates"

  providers = {
    aws            = aws
    aws.cloudfront = aws.cloudfront
  }

  env                           = var.env
  env_slug                      = var.env_slug
  aws_region                    = var.aws_region
  project_prefix                = var.project_prefix
  project_name                  = var.project_name
  name_prefix                   = var.name_prefix
  tags                          = var.tags
  api_domain_name               = var.api_domain_name
  cac_domain_name               = var.cac_domain_name
  admin_domain_name             = var.admin_domain_name
  docs_domain_name              = var.docs_domain_name
  alb_certificate_region        = var.alb_certificate_region
  cloudfront_certificate_region = var.cloudfront_certificate_region
}
