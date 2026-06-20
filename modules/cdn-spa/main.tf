locals {
  bucket_name                  = "${var.name_prefix}-s3-${var.app_name}-gbl-01"
  cloudfront_distribution_name = "${var.name_prefix}-cloudfront-${var.app_name}-gbl-01"
  viewer_certificate_region    = "us-east-1"
}
