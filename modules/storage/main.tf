locals {
  media_bucket_name   = "${var.name_prefix}-s3-media-reg-01"
  uploads_bucket_name = "${var.name_prefix}-s3-uploads-reg-01"
  reports_bucket_name = "${var.name_prefix}-s3-reports-reg-01"

  # One map drives all three application buckets. Names already follow the
  # global S3 naming convention from naming-conventions.md.
  buckets = {
    media = {
      bucket_name = local.media_bucket_name
      component   = "media"
    }
    uploads = {
      bucket_name = local.uploads_bucket_name
      component   = "uploads"
    }
    reports = {
      bucket_name = local.reports_bucket_name
      component   = "reports"
    }
  }
}

resource "aws_s3_bucket" "this" {
  for_each = local.buckets

  bucket = each.value.bucket_name

  tags = merge(var.tags, {
    Name      = each.value.bucket_name
    FullName  = each.value.bucket_name
    Stack     = "storage"
    Component = each.value.component
    App       = "backend"
    DataClass = "restricted"
  })
}

# Disable ACLs entirely; the bucket owner owns every object. Required for the
# CloudFront/ECS access model and avoids legacy ACL pitfalls.
resource "aws_s3_bucket_ownership_controls" "this" {
  for_each = local.buckets

  bucket = aws_s3_bucket.this[each.key].id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

# Private by default. No public access on any application bucket.
resource "aws_s3_bucket_public_access_block" "this" {
  for_each = local.buckets

  bucket = aws_s3_bucket.this[each.key].id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Staging uses SSE-S3 (AES256) per decision G4. SSE-S3 means the ECS task role
# needs no extra kms:GenerateDataKey/Decrypt grant for presigned PUT/GET, so
# presigned uploads/downloads do not 403. If this is ever switched to SSE-KMS,
# the backend task role must be granted those KMS actions on the bucket key.
# Codex PR#3 (P1, valid): bucket_key_enabled is SSE-KMS only — do not set it
# alongside AES256. Removed in 30db989.
#trivy:ignore:AWS-0132 SSE-S3 is an explicit day-one cost/control decision; no customer-managed KMS for staging.
resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  for_each = local.buckets

  bucket = aws_s3_bucket.this[each.key].id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_versioning" "this" {
  for_each = local.buckets

  bucket = aws_s3_bucket.this[each.key].id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "this" {
  for_each = local.buckets

  bucket = aws_s3_bucket.this[each.key].id

  # Reclaim storage from aborted multipart uploads and old object versions.
  rule {
    id     = "abort-incomplete-multipart-uploads"
    status = "Enabled"

    filter {}

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }

  rule {
    id     = "expire-noncurrent-versions"
    status = "Enabled"

    filter {}

    noncurrent_version_expiration {
      noncurrent_days = 90
    }
  }

  # Ensure versioning is configured before lifecycle rules that reference it.
  depends_on = [aws_s3_bucket_versioning.this]
}
