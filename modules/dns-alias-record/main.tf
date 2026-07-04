resource "aws_route53_record" "this" {
  zone_id         = var.hosted_zone_id
  name            = var.record_name
  type            = "A"
  allow_overwrite = var.allow_overwrite

  alias {
    name                   = var.alias_dns_name
    zone_id                = var.alias_zone_id
    evaluate_target_health = var.evaluate_target_health
  }
}
