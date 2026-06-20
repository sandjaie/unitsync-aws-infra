locals {
  zone_lookup_name = var.domain_name

  managed_records = [
    var.api_domain_name,
    var.cac_domain_name,
    var.admin_domain_name,
    var.docs_domain_name,
  ]
}
