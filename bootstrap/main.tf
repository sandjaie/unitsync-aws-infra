data "aws_caller_identity" "current" {}

locals {
  name_prefix = "${var.project_prefix}-${var.env_slug}-${var.aws_region}"
  environment = {
    stg    = "staging"
    prod   = "production"
    shared = "shared"
  }[var.env_slug]

  kms_key_full_name = "${local.name_prefix}-kms-key-tfstate-reg-01"

  # Populated only in the shared account so staging/production Terragrunt
  # dependency blocks (e.g. envs/*/backend-service -> envs/shared/registry)
  # can read shared/* state objects directly from this bucket.
  state_reader_principal_arns = [for id in var.state_reader_account_ids : "arn:aws:iam::${id}:root"]
}

resource "aws_s3_bucket" "state" {
  bucket = var.state_bucket_name

  tags = {
    Component = "tfstate"
    FullName  = var.state_bucket_name
    Purpose   = "opentofu-state"
    DataClass = "restricted"
    Scope     = "reg"
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_kms_key" "state" {
  count = var.enable_state_kms ? 1 : 0

  description             = "KMS key for UnitSync OpenTofu state (${var.env_slug})"
  deletion_window_in_days = 30
  enable_key_rotation     = true

  # Cross-account readers need kms:Decrypt on top of the S3 bucket policy
  # below because SSE-KMS objects are gated by the key policy, not just S3.
  # Falls back to the AWS-managed default policy when no readers are
  # configured, matching prior behavior.
  policy = length(local.state_reader_principal_arns) > 0 ? jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "EnableIamUserPermissions"
        Effect    = "Allow"
        Principal = { AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root" }
        Action    = "kms:*"
        Resource  = "*"
      },
      {
        Sid       = "AllowCrossAccountSharedStateDecrypt"
        Effect    = "Allow"
        Principal = { AWS = local.state_reader_principal_arns }
        Action    = ["kms:Decrypt", "kms:DescribeKey"]
        Resource  = "*"
        Condition = {
          StringEquals = {
            "kms:ViaService" = "s3.${var.aws_region}.amazonaws.com"
          }
        }
      }
    ]
  }) : null

  tags = {
    Component = "kms"
    FullName  = local.kms_key_full_name
    Purpose   = "opentofu-state-encryption"
    DataClass = "restricted"
    Scope     = "reg"
  }
}

resource "aws_kms_alias" "state" {
  count = var.enable_state_kms ? 1 : 0

  name          = "alias/${local.name_prefix}-kms-key-tfstate-reg-01"
  target_key_id = aws_kms_key.state[0].key_id
}

resource "aws_s3_bucket_versioning" "state" {
  bucket = aws_s3_bucket.state.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "state" {
  bucket = aws_s3_bucket.state.id

  rule {
    apply_server_side_encryption_by_default {
      kms_master_key_id = var.enable_state_kms ? aws_kms_key.state[0].arn : null
      sse_algorithm     = var.enable_state_kms ? "aws:kms" : "AES256"
    }
  }
}

resource "aws_s3_bucket_policy" "cross_account_shared_state_read" {
  count = length(local.state_reader_principal_arns) > 0 ? 1 : 0

  bucket = aws_s3_bucket.state.id

  # Scoped to the shared/* key prefix only: today that's envs/shared/registry,
  # so staging/production backend-service stacks can resolve the "registry"
  # Terragrunt dependency. Terragrunt's dependency-output fetch uses whatever
  # AWS credentials are active in the calling account, so without this grant
  # cross-account s3:GetObject fails with AccessDenied even though mock
  # outputs are configured (mocks only cover missing state, not denied
  # access).
  #
  # ListBucket is required alongside GetObject: OpenTofu's S3 backend calls
  # ListBucket on the bucket itself (not just GetObject on the key) even for
  # plain state reads (https://opentofu.org/docs/language/settings/backends/s3/#s3-bucket-permissions).
  # Without it, cross-account callers still get AccessDenied unless they opt
  # into Terragrunt's experimental direct-state-fetch path
  # (TG_DEPENDENCY_FETCH_OUTPUT_FROM_STATE), which we don't require callers to set.
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AllowCrossAccountSharedStateRead"
        Effect    = "Allow"
        Principal = { AWS = local.state_reader_principal_arns }
        Action    = "s3:GetObject"
        Resource  = "${aws_s3_bucket.state.arn}/shared/*"
      },
      {
        Sid       = "AllowCrossAccountSharedStateList"
        Effect    = "Allow"
        Principal = { AWS = local.state_reader_principal_arns }
        Action    = "s3:ListBucket"
        Resource  = aws_s3_bucket.state.arn
        Condition = {
          StringLike = {
            "s3:prefix" = ["shared/*"]
          }
        }
      }
    ]
  })
}

resource "aws_s3_bucket_public_access_block" "state" {
  bucket = aws_s3_bucket.state.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
