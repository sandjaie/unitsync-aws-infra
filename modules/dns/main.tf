locals {
  zone_lookup_name          = var.domain_name
  cloudfront_hosted_zone_id = "Z2FDTNDATAQYW2"

  # This module owns NO Route 53 resources. DNS provisioning stays in the shared
  # account (decisions §2): workload stacks only describe the records they need,
  # and the shared-account DNS process publishes them against the hosted zone.
  #
  # managed_records is that contract — the set of records the shared account
  # should publish for this environment, with the alias targets the workload
  # stacks produced.
  managed_records = [
    {
      name    = var.api_domain_name
      type    = "A"
      routing = "alias"
      target  = var.alb_dns_name
      zone_id = var.alb_zone_id
      surface = "backend-api"
    },
    {
      name    = var.cac_domain_name
      type    = "A"
      routing = "alias-wildcard-tenant"
      target  = var.cac_cf_domain
      zone_id = local.cloudfront_hosted_zone_id
      surface = "cac"
    },
    {
      name    = var.admin_domain_name
      type    = "A"
      routing = "alias"
      target  = var.admin_cf_domain
      zone_id = local.cloudfront_hosted_zone_id
      surface = "platform-admin"
    },
    {
      name    = var.docs_domain_name
      type    = "A"
      routing = "alias"
      target  = var.docs_cf_domain
      zone_id = local.cloudfront_hosted_zone_id
      surface = "docs"
    },
  ]
}
