locals {
  api_certificate_name   = "${var.name_prefix}-certificate-api-reg-01"
  cac_certificate_name   = "${var.project_prefix}-${var.env_slug}-us-east-1-certificate-cac-gbl-01"
  admin_certificate_name = "${var.project_prefix}-${var.env_slug}-us-east-1-certificate-platform-admin-gbl-01"
  docs_certificate_name  = "${var.project_prefix}-${var.env_slug}-us-east-1-certificate-docs-gbl-01"
}

# API certificate for the ALB listener. Created in the environment's region
# (ap-south-1) via the default aws provider. DNS validation records are
# published by the shared account that owns the hosted zone — this module does
# not create Route53 records.
resource "aws_acm_certificate" "api" {
  domain_name       = var.api_domain_name
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }

  tags = merge(var.tags, {
    Name      = local.api_certificate_name
    FullName  = local.api_certificate_name
    Stack     = "certificates"
    Component = "api"
  })
}

# CAC wildcard certificate for the CloudFront distribution. CloudFront requires
# certificates in us-east-1, so this uses the aws.cloudfront provider alias.
resource "aws_acm_certificate" "cac" {
  provider = aws.cloudfront

  domain_name       = var.cac_domain_name
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }

  tags = merge(var.tags, {
    Name      = local.cac_certificate_name
    FullName  = local.cac_certificate_name
    Stack     = "certificates"
    Component = "cac"
  })
}

# Platform Admin frontend certificate for its CloudFront distribution (us-east-1).
resource "aws_acm_certificate" "admin" {
  provider = aws.cloudfront

  domain_name       = var.admin_domain_name
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }

  tags = merge(var.tags, {
    Name      = local.admin_certificate_name
    FullName  = local.admin_certificate_name
    Stack     = "certificates"
    Component = "platform-admin"
  })
}

# Docs site certificate for its CloudFront distribution (us-east-1).
resource "aws_acm_certificate" "docs" {
  provider = aws.cloudfront

  domain_name       = var.docs_domain_name
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }

  tags = merge(var.tags, {
    Name      = local.docs_certificate_name
    FullName  = local.docs_certificate_name
    Stack     = "certificates"
    Component = "docs"
  })
}
