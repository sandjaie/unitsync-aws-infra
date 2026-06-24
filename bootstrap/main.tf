data "aws_caller_identity" "current" {}

locals {
  name_prefix = "${var.project_prefix}-${var.env_slug}-${var.aws_region}"
  environment = {
    stg    = "staging"
    prod   = "production"
    shared = "shared"
  }[var.env_slug]

  kms_key_full_name = "${local.name_prefix}-kms-key-tfstate-reg-01"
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

resource "aws_s3_bucket_public_access_block" "state" {
  bucket = aws_s3_bucket.state.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
