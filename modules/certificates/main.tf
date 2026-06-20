locals {
  api_certificate_name   = "${var.name_prefix}-certificate-api-reg-01"
  cac_certificate_name   = "${var.project_prefix}-${var.env_slug}-us-east-1-certificate-cac-gbl-01"
  admin_certificate_name = "${var.project_prefix}-${var.env_slug}-us-east-1-certificate-platform-admin-gbl-01"
  docs_certificate_name  = "${var.project_prefix}-${var.env_slug}-us-east-1-certificate-docs-gbl-01"
}
