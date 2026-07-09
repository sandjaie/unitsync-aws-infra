locals {
  bucket_name = "${var.name_prefix}-s3-artifacts-reg-01"
}

# Shared frontend build artifact store. Build principals write tarballs under
# frontend/<app>/; deploy principals read them to sync into per-env SPA buckets.
resource "aws_s3_bucket" "this" {
  bucket = local.bucket_name

  tags = merge(var.tags, {
    Name      = local.bucket_name
    FullName  = local.bucket_name
    Stack     = "artifacts"
    Component = "frontend-build"
    DataClass = "internal"
  })
}

resource "aws_s3_bucket_ownership_controls" "this" {
  bucket = aws_s3_bucket.this.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_public_access_block" "this" {
  bucket = aws_s3_bucket.this.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# SSE-S3 matches the staging storage baseline (decision G4). Workload roles need
# no extra KMS grants for artifact upload/download.
#trivy:ignore:AWS-0132 SSE-S3 is an explicit day-one cost/control decision; no customer-managed KMS for shared artifacts.
resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  bucket = aws_s3_bucket.this.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_versioning" "this" {
  bucket = aws_s3_bucket.this.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "this" {
  bucket = aws_s3_bucket.this.id

  rule {
    id     = "abort-incomplete-multipart-uploads"
    status = "Enabled"

    filter {
      prefix = "frontend/"
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }

  rule {
    id     = "expire-frontend-artifacts"
    status = "Enabled"

    filter {
      prefix = "frontend/"
    }

    expiration {
      days = var.frontend_artifact_expiration_days
    }
  }

  rule {
    id     = "expire-noncurrent-frontend-versions"
    status = "Enabled"

    filter {
      prefix = "frontend/"
    }

    noncurrent_version_expiration {
      noncurrent_days = var.frontend_artifact_expiration_days
    }
  }

  depends_on = [aws_s3_bucket_versioning.this]
}

# Asymmetric cross-account access: build accounts may PutObject; deploy accounts
# may GetObject + ListBucket only. Deploy accounts are intentionally omitted from
# the write statement so env deploy roles cannot publish artifacts.
data "aws_iam_policy_document" "cross_account_access" {
  dynamic "statement" {
    for_each = length(var.build_account_ids) > 0 ? [1] : []

    content {
      sid    = "AllowCrossAccountFrontendArtifactWrite"
      effect = "Allow"

      principals {
        type        = "AWS"
        identifiers = [for id in var.build_account_ids : "arn:aws:iam::${id}:root"]
      }

      actions = [
        "s3:PutObject",
      ]

      resources = [
        "${aws_s3_bucket.this.arn}/frontend/*",
      ]
    }
  }

  dynamic "statement" {
    for_each = length(var.deploy_account_ids) > 0 ? [1] : []

    content {
      sid    = "AllowCrossAccountFrontendArtifactRead"
      effect = "Allow"

      principals {
        type        = "AWS"
        identifiers = [for id in var.deploy_account_ids : "arn:aws:iam::${id}:root"]
      }

      actions = [
        "s3:GetObject",
      ]

      resources = [
        "${aws_s3_bucket.this.arn}/frontend/*",
      ]
    }
  }

  dynamic "statement" {
    for_each = length(var.deploy_account_ids) > 0 ? [1] : []

    content {
      sid    = "AllowCrossAccountFrontendArtifactList"
      effect = "Allow"

      principals {
        type        = "AWS"
        identifiers = [for id in var.deploy_account_ids : "arn:aws:iam::${id}:root"]
      }

      actions = [
        "s3:ListBucket",
      ]

      resources = [
        aws_s3_bucket.this.arn,
      ]

      condition {
        test     = "StringLike"
        variable = "s3:prefix"
        values   = ["frontend/*"]
      }
    }
  }
}

resource "aws_s3_bucket_policy" "cross_account_access" {
  count = length(var.build_account_ids) > 0 || length(var.deploy_account_ids) > 0 ? 1 : 0

  bucket = aws_s3_bucket.this.id
  policy = data.aws_iam_policy_document.cross_account_access.json

  depends_on = [aws_s3_bucket_public_access_block.this]
}
