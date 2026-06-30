locals {
  bucket_name                  = "${var.name_prefix}-s3-${var.app_name}-gbl-01"
  cloudfront_distribution_name = "${var.name_prefix}-cloudfront-${var.app_name}-gbl-01"
  viewer_certificate_region    = "us-east-1"

  # docs is a static Docusaurus site (real 404 page); cac and platform-admin
  # are client-side-routed SPAs that must fall back to index.html.
  is_docs = var.app_name == "docs"

  # AWS managed "CachingOptimized" cache policy.
  caching_optimized_policy_id = "658327ea-f89d-4fab-a63d-7e88639e58f6"
}

# Private origin bucket. No public access; CloudFront reads it via OAC only.
resource "aws_s3_bucket" "this" {
  bucket = local.bucket_name

  tags = merge(var.tags, {
    Name      = local.bucket_name
    FullName  = local.bucket_name
    Stack     = "frontend"
    Component = var.app_name
    DataClass = "public"
  })
}

# Disable ACLs entirely; the bucket owner owns every object. Required for the
# CloudFront OAC access model and avoids legacy ACL pitfalls.
resource "aws_s3_bucket_ownership_controls" "this" {
  bucket = aws_s3_bucket.this.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

# Private by default. The bucket is reachable only through CloudFront.
resource "aws_s3_bucket_public_access_block" "this" {
  bucket = aws_s3_bucket.this.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# SSE-S3 (AES256) per decision G4.
# Codex PR#3 (P1, valid): bucket_key_enabled is SSE-KMS only — do not set it
# alongside AES256. Removed in 30db989.
#trivy:ignore:AWS-0132 SSE-S3 is an explicit day-one cost/control decision; no customer-managed KMS for staging.
resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  bucket = aws_s3_bucket.this.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Origin Access Control lets CloudFront sign requests to the private S3 origin
# with SigV4 (the modern replacement for Origin Access Identity).
resource "aws_cloudfront_origin_access_control" "this" {
  name                              = local.bucket_name
  description                       = "OAC for ${local.bucket_name}"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

#trivy:ignore:AWS-0011 WAF is intentionally deferred for day-one cost control.
resource "aws_cloudfront_distribution" "this" {
  enabled             = true
  is_ipv6_enabled     = true
  comment             = local.cloudfront_distribution_name
  default_root_object = "index.html"
  price_class         = "PriceClass_100"
  aliases             = [var.domain_name]

  origin {
    domain_name              = aws_s3_bucket.this.bucket_regional_domain_name
    origin_id                = local.bucket_name
    origin_access_control_id = aws_cloudfront_origin_access_control.this.id
  }

  default_cache_behavior {
    target_origin_id       = local.bucket_name
    viewer_protocol_policy = "redirect-to-https"
    allowed_methods        = ["GET", "HEAD", "OPTIONS"]
    cached_methods         = ["GET", "HEAD"]
    compress               = true
    cache_policy_id        = local.caching_optimized_policy_id
  }

  # SPA fallback: client-side routes (cac, platform-admin) must serve
  # index.html with a 200 so the router can resolve the path. Docs is a static
  # site and returns its real 404 page with a 404 status.
  dynamic "custom_error_response" {
    for_each = local.is_docs ? [403, 404] : []
    content {
      error_code         = custom_error_response.value
      response_code      = 404
      response_page_path = "/404.html"
    }
  }

  dynamic "custom_error_response" {
    for_each = local.is_docs ? [] : [403, 404]
    content {
      error_code         = custom_error_response.value
      response_code      = 200
      response_page_path = "/index.html"
    }
  }

  viewer_certificate {
    acm_certificate_arn      = var.certificate_arn
    ssl_support_method       = "sni-only"
    minimum_protocol_version = "TLSv1.2_2021"
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  tags = merge(var.tags, {
    Name      = local.cloudfront_distribution_name
    FullName  = local.cloudfront_distribution_name
    Stack     = "frontend"
    Component = var.app_name
  })
}

# Allow only this CloudFront distribution to read objects from the bucket.
data "aws_iam_policy_document" "bucket" {
  statement {
    sid     = "AllowCloudFrontServicePrincipalReadOnly"
    effect  = "Allow"
    actions = ["s3:GetObject"]

    resources = ["${aws_s3_bucket.this.arn}/*"]

    principals {
      type        = "Service"
      identifiers = ["cloudfront.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "AWS:SourceArn"
      values   = [aws_cloudfront_distribution.this.arn]
    }
  }
}

resource "aws_s3_bucket_policy" "this" {
  bucket = aws_s3_bucket.this.id
  policy = data.aws_iam_policy_document.bucket.json

  # The public access block can otherwise reject the bucket policy attach.
  depends_on = [aws_s3_bucket_public_access_block.this]
}
