module "route53_zone" {
  source = "${path.module}/../../modules/route53-zone"

  zone_name = var.route53_zone_name
  comment   = var.route53_zone_comment
  tags      = var.tags
}
