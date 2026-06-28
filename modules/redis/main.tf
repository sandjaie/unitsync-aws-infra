locals {
  cluster_name      = "${var.name_prefix}-elasticache-valkey-core-reg-01"
  subnet_group_name = "${var.name_prefix}-elasticache-subnet-group-valkey-core-reg-01"

  # ElastiCache replication_group_id is constrained: 1-40 chars, alphanumeric +
  # hyphens, must start with a letter. The readable cluster_name above exceeds
  # 40 chars, so we derive a short stable id here and keep the long readable
  # name in tags (Name/FullName).
  replication_group_id  = "us-${var.env_slug}-valkey-core-01"
  auth_secret_name      = "/${var.project_prefix}/${var.env_slug}/cache/valkey/auth-token"
  auth_secret_full_name = "${var.name_prefix}-secrets-manager-valkey-auth-token-reg-01"
}

resource "random_password" "auth_token" {
  length  = 32
  special = false
}

resource "aws_secretsmanager_secret" "auth_token" {
  name        = local.auth_secret_name
  description = "UnitSync Valkey auth token (${var.env})."

  recovery_window_in_days = 7

  tags = merge(var.tags, {
    Name      = local.auth_secret_full_name
    FullName  = local.auth_secret_full_name
    Stack     = "cache"
    Component = "valkey-auth"
    DataClass = "restricted"
  })
}

resource "aws_secretsmanager_secret_version" "auth_token" {
  secret_id     = aws_secretsmanager_secret.auth_token.id
  secret_string = random_password.auth_token.result
}

# Private subnet group for the Valkey cluster. Placing the cluster in private
# subnets keeps it off any public route; access is restricted to the attached
# security group.
resource "aws_elasticache_subnet_group" "this" {
  name       = local.subnet_group_name
  subnet_ids = var.private_subnet_ids

  tags = merge(var.tags, {
    Name      = local.subnet_group_name
    FullName  = local.subnet_group_name
    Stack     = "cache"
    Component = "valkey-core"
  })
}

# ElastiCache Valkey (engine decision §1: Valkey is the chosen engine even though
# the module dir is named "redis"). Single-node staging cluster.
#
resource "aws_elasticache_replication_group" "this" {
  replication_group_id = local.replication_group_id
  description          = local.cluster_name

  engine         = "valkey"
  engine_version = var.engine_version
  node_type      = var.node_type
  port           = 6379

  num_cache_clusters         = 1
  automatic_failover_enabled = false

  subnet_group_name  = aws_elasticache_subnet_group.this.name
  security_group_ids = [var.security_group_id]

  at_rest_encryption_enabled = true
  transit_encryption_enabled = true
  auth_token                 = random_password.auth_token.result

  tags = merge(var.tags, {
    Name      = local.cluster_name
    FullName  = local.cluster_name
    Stack     = "cache"
    Component = "valkey-core"
  })
}
