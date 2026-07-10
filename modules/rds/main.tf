locals {
  instance_name        = "${var.name_prefix}-rds-postgres-core-reg-01"
  subnet_group_name    = "${var.name_prefix}-rds-subnet-group-postgres-core-reg-01"
  parameter_group_name = "${var.name_prefix}-rds-parameter-group-postgres-core-reg-01"

  # Parameter group family is "postgres<major>". Derive the major version from
  # engine_version, which may be "16", "18", or "18.4".
  engine_major           = split(".", var.engine_version)[0]
  parameter_group_family = "postgres${local.engine_major}"

  # Codex PR#3 (P2, valid): production must not default to an instance that can
  # be destroyed without an RDS final snapshot. Derive safe-by-default values
  # from env when the caller does not explicitly override them.
  deletion_protection = var.deletion_protection != null ? var.deletion_protection : var.env == "production"
  skip_final_snapshot = var.skip_final_snapshot != null ? var.skip_final_snapshot : var.env != "production"
}

# Subnet group placing the instance in the private (data) subnets only.
resource "aws_db_subnet_group" "this" {
  name       = local.subnet_group_name
  subnet_ids = var.private_subnet_ids

  tags = merge(var.tags, {
    Name      = local.subnet_group_name
    FullName  = local.subnet_group_name
    Stack     = "postgres"
    Component = "core"
  })
}

# Force TLS on every connection. The app's DATABASE_URL uses sslmode=require, so
# RDS rejecting plaintext connections is the intended, fail-closed behaviour.
resource "aws_db_parameter_group" "this" {
  name   = local.parameter_group_name
  family = local.parameter_group_family

  parameter {
    name  = "rds.force_ssl"
    value = "1"
  }

  tags = merge(var.tags, {
    Name      = local.parameter_group_name
    FullName  = local.parameter_group_name
    Stack     = "postgres"
    Component = "core"
  })

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_db_instance" "this" {
  identifier     = local.instance_name
  engine         = "postgres"
  engine_version = var.engine_version
  instance_class = var.instance_class

  allocated_storage = var.allocated_storage
  storage_encrypted = true

  db_name  = var.db_name
  username = "app"

  # RDS generates and stores the master password in a managed Secrets Manager
  # secret. No password is ever present in code or state.
  manage_master_user_password = true

  db_subnet_group_name   = aws_db_subnet_group.this.name
  parameter_group_name   = aws_db_parameter_group.this.name
  vpc_security_group_ids = [var.security_group_id]

  publicly_accessible = false
  multi_az            = false

  backup_retention_period    = 7
  auto_minor_version_upgrade = true

  deletion_protection = local.deletion_protection
  skip_final_snapshot = local.skip_final_snapshot

  tags = merge(var.tags, {
    Name      = local.instance_name
    FullName  = local.instance_name
    Stack     = "postgres"
    Component = "core"
  })

  lifecycle {
    ignore_changes = []
  }
}
