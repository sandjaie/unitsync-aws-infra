locals {
  bucket_name                  = "${var.project_prefix}-${var.app_name}-${var.env_slug}-${var.aws_region}-gbl-01"
  cloudfront_distribution_name = "${var.name_prefix}-cloudfront-${var.app_name}-gbl-01"
}
