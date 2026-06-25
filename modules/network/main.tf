locals {
  vpc_name = "${var.name_prefix}-vpc-main-reg-01"

  # Pick the first var.az_count AZs available in the region. Index 0 -> letter a,
  # 1 -> b, ... so zonal resource names get a stable AZ-letter scope.
  az_indices = range(var.az_count)
  az_names   = slice(data.aws_availability_zones.available.names, 0, var.az_count)

  # Map each tier to a map keyed by az index. Subnet CIDRs are carved out of the
  # VPC CIDR with cidrsubnet(). We reserve /20 blocks (newbits = 20 - vpc mask is
  # not assumed; instead use a fixed newbits of 4 against a /16 -> /20 blocks),
  # then offset each tier so the three tiers never overlap.
  #
  # newbits = 4 -> up to 16 subnets. Layout (for az_count up to 4):
  #   public      -> netnum 0..(az_count-1)
  #   private-app  -> netnum 4..(4+az_count-1)
  #   private-data -> netnum 8..(8+az_count-1)
  subnet_newbits      = 4
  public_offset       = 0
  private_app_offset  = 4
  private_data_offset = 8

  az_letter = { for i in local.az_indices : i => substr(local.az_names[i], -1, 1) }

  public_subnets = {
    for i in local.az_indices : i => {
      az         = local.az_names[i]
      cidr_block = cidrsubnet(var.cidr_block, local.subnet_newbits, local.public_offset + i)
      name       = "${var.name_prefix}-subnet-public-${local.az_letter[i]}-01"
    }
  }

  private_app_subnets = {
    for i in local.az_indices : i => {
      az         = local.az_names[i]
      cidr_block = cidrsubnet(var.cidr_block, local.subnet_newbits, local.private_app_offset + i)
      name       = "${var.name_prefix}-subnet-private-app-${local.az_letter[i]}-01"
    }
  }

  private_data_subnets = {
    for i in local.az_indices : i => {
      az         = local.az_names[i]
      cidr_block = cidrsubnet(var.cidr_block, local.subnet_newbits, local.private_data_offset + i)
      name       = "${var.name_prefix}-subnet-private-data-${local.az_letter[i]}-01"
    }
  }

  security_group_names = {
    alb      = "${var.name_prefix}-sec-grp-alb-public-reg-01"
    backend  = "${var.name_prefix}-sec-grp-ecs-backend-reg-01"
    postgres = "${var.name_prefix}-sec-grp-rds-postgres-reg-01"
    cache    = "${var.name_prefix}-sec-grp-cache-core-reg-01"
  }

  # NAT egress lives in a single AZ (staging has none; production uses one NAT to
  # keep cost down). All private-app subnets route through the same NAT gateway.
  nat_az_index = 0

  egress_mode = var.enable_nat_gateway ? "nat-gateway" : var.enable_vpc_endpoints ? "vpc-endpoints" : "public-ip"
}

data "aws_availability_zones" "available" {
  state = "available"
}

# ---------------------------------------------------------------------------
# VPC + Internet Gateway
# ---------------------------------------------------------------------------

resource "aws_vpc" "main" {
  cidr_block           = var.cidr_block
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(var.tags, {
    Name      = local.vpc_name
    FullName  = local.vpc_name
    Stack     = "network"
    Component = "vpc"
  })
}

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = merge(var.tags, {
    Name      = "${var.name_prefix}-internet-gateway-main-reg-01"
    FullName  = "${var.name_prefix}-internet-gateway-main-reg-01"
    Stack     = "network"
    Component = "internet-gateway"
  })
}

# ---------------------------------------------------------------------------
# Subnets (three tiers across az_count AZs)
# ---------------------------------------------------------------------------

resource "aws_subnet" "public" {
  for_each = local.public_subnets

  vpc_id                  = aws_vpc.main.id
  availability_zone       = each.value.az
  cidr_block              = each.value.cidr_block
  map_public_ip_on_launch = true

  tags = merge(var.tags, {
    Name      = each.value.name
    FullName  = each.value.name
    Stack     = "network"
    Component = "subnet-public"
  })
}

resource "aws_subnet" "private_app" {
  for_each = local.private_app_subnets

  vpc_id            = aws_vpc.main.id
  availability_zone = each.value.az
  cidr_block        = each.value.cidr_block

  tags = merge(var.tags, {
    Name      = each.value.name
    FullName  = each.value.name
    Stack     = "network"
    Component = "subnet-private-app"
  })
}

resource "aws_subnet" "private_data" {
  for_each = local.private_data_subnets

  vpc_id            = aws_vpc.main.id
  availability_zone = each.value.az
  cidr_block        = each.value.cidr_block

  tags = merge(var.tags, {
    Name      = each.value.name
    FullName  = each.value.name
    Stack     = "network"
    Component = "subnet-private-data"
  })
}

# ---------------------------------------------------------------------------
# Public routing -> Internet Gateway
# ---------------------------------------------------------------------------

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  tags = merge(var.tags, {
    Name      = "${var.name_prefix}-route-table-public-reg-01"
    FullName  = "${var.name_prefix}-route-table-public-reg-01"
    Stack     = "network"
    Component = "route-table-public"
  })
}

resource "aws_route" "public_internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.main.id
}

resource "aws_route_table_association" "public" {
  for_each = aws_subnet.public

  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

# ---------------------------------------------------------------------------
# NAT Gateway (only when enable_nat_gateway) — single NAT in one AZ
# ---------------------------------------------------------------------------

resource "aws_eip" "nat" {
  count = var.enable_nat_gateway ? 1 : 0

  domain = "vpc"

  tags = merge(var.tags, {
    Name      = "${var.name_prefix}-eip-nat-${local.az_letter[local.nat_az_index]}-01"
    FullName  = "${var.name_prefix}-eip-nat-${local.az_letter[local.nat_az_index]}-01"
    Stack     = "network"
    Component = "eip-nat"
  })
}

resource "aws_nat_gateway" "main" {
  count = var.enable_nat_gateway ? 1 : 0

  allocation_id = aws_eip.nat[0].id
  subnet_id     = aws_subnet.public[local.nat_az_index].id

  tags = merge(var.tags, {
    Name      = "${var.name_prefix}-nat-gateway-main-${local.az_letter[local.nat_az_index]}-01"
    FullName  = "${var.name_prefix}-nat-gateway-main-${local.az_letter[local.nat_az_index]}-01"
    Stack     = "network"
    Component = "nat-gateway"
  })

  depends_on = [aws_internet_gateway.main]
}

# ---------------------------------------------------------------------------
# Private routing
# private-app subnets: egress via NAT (when enabled), otherwise local-only.
# private-data subnets: local-only, no internet egress.
# ---------------------------------------------------------------------------

resource "aws_route_table" "private_app" {
  for_each = local.private_app_subnets

  vpc_id = aws_vpc.main.id

  tags = merge(var.tags, {
    Name      = "${var.name_prefix}-route-table-private-app-${local.az_letter[each.key]}-01"
    FullName  = "${var.name_prefix}-route-table-private-app-${local.az_letter[each.key]}-01"
    Stack     = "network"
    Component = "route-table-private-app"
  })
}

resource "aws_route" "private_app_nat" {
  for_each = var.enable_nat_gateway ? local.private_app_subnets : {}

  route_table_id         = aws_route_table.private_app[each.key].id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.main[0].id
}

resource "aws_route_table_association" "private_app" {
  for_each = aws_subnet.private_app

  subnet_id      = each.value.id
  route_table_id = aws_route_table.private_app[each.key].id
}

resource "aws_route_table" "private_data" {
  for_each = local.private_data_subnets

  vpc_id = aws_vpc.main.id

  tags = merge(var.tags, {
    Name      = "${var.name_prefix}-route-table-private-data-${local.az_letter[each.key]}-01"
    FullName  = "${var.name_prefix}-route-table-private-data-${local.az_letter[each.key]}-01"
    Stack     = "network"
    Component = "route-table-private-data"
  })
}

resource "aws_route_table_association" "private_data" {
  for_each = aws_subnet.private_data

  subnet_id      = each.value.id
  route_table_id = aws_route_table.private_data[each.key].id
}

# ---------------------------------------------------------------------------
# VPC Endpoints (only when enable_vpc_endpoints)
# Gateway endpoints (s3, dynamodb) attach to route tables; interface endpoints
# attach to private-app subnets and use the backend SG.
# ---------------------------------------------------------------------------

locals {
  gateway_endpoint_services   = ["s3", "dynamodb"]
  endpoint_services           = var.enable_vpc_endpoints ? toset(var.vpc_endpoint_services) : toset([])
  gateway_endpoints           = { for s in local.endpoint_services : s => s if contains(local.gateway_endpoint_services, s) }
  interface_endpoints         = { for s in local.endpoint_services : s => s if !contains(local.gateway_endpoint_services, s) }
  private_route_table_ids_all = concat([for rt in aws_route_table.private_app : rt.id], [for rt in aws_route_table.private_data : rt.id])
}

resource "aws_vpc_endpoint" "gateway" {
  for_each = local.gateway_endpoints

  vpc_id            = aws_vpc.main.id
  service_name      = "com.amazonaws.${var.aws_region}.${each.value}"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = local.private_route_table_ids_all

  tags = merge(var.tags, {
    Name      = "${var.name_prefix}-vpc-endpoint-${replace(each.value, ".", "-")}-reg-01"
    FullName  = "${var.name_prefix}-vpc-endpoint-${replace(each.value, ".", "-")}-reg-01"
    Stack     = "network"
    Component = "vpc-endpoint-gateway"
  })
}

resource "aws_vpc_endpoint" "interface" {
  for_each = local.interface_endpoints

  vpc_id              = aws_vpc.main.id
  service_name        = "com.amazonaws.${var.aws_region}.${each.value}"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = [for s in aws_subnet.private_app : s.id]
  security_group_ids  = [aws_security_group.backend.id]
  private_dns_enabled = true

  tags = merge(var.tags, {
    Name      = "${var.name_prefix}-vpc-endpoint-${replace(each.value, ".", "-")}-reg-01"
    FullName  = "${var.name_prefix}-vpc-endpoint-${replace(each.value, ".", "-")}-reg-01"
    Stack     = "network"
    Component = "vpc-endpoint-interface"
  })
}

# ---------------------------------------------------------------------------
# Security groups
# ---------------------------------------------------------------------------

resource "aws_security_group" "alb" {
  name        = local.security_group_names.alb
  description = "Public ALB ingress on 80/443."
  vpc_id      = aws_vpc.main.id

  tags = merge(var.tags, {
    Name      = local.security_group_names.alb
    FullName  = local.security_group_names.alb
    Stack     = "network"
    Component = "alb"
  })
}

resource "aws_vpc_security_group_ingress_rule" "alb_http" {
  security_group_id = aws_security_group.alb.id
  description       = "HTTP from anywhere."
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
}

resource "aws_vpc_security_group_ingress_rule" "alb_https" {
  security_group_id = aws_security_group.alb.id
  description       = "HTTPS from anywhere."
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
}

resource "aws_vpc_security_group_egress_rule" "alb_all" {
  security_group_id = aws_security_group.alb.id
  description       = "All egress."
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

resource "aws_security_group" "backend" {
  name        = local.security_group_names.backend
  description = "ECS backend inbound from ALB only."
  vpc_id      = aws_vpc.main.id

  tags = merge(var.tags, {
    Name      = local.security_group_names.backend
    FullName  = local.security_group_names.backend
    Stack     = "network"
    Component = "backend"
  })
}

resource "aws_vpc_security_group_ingress_rule" "backend_from_alb" {
  security_group_id            = aws_security_group.backend.id
  description                  = "Backend app port from ALB SG."
  referenced_security_group_id = aws_security_group.alb.id
  ip_protocol                  = "tcp"
  from_port                    = 3000
  to_port                      = 3000
}

resource "aws_vpc_security_group_egress_rule" "backend_all" {
  security_group_id = aws_security_group.backend.id
  description       = "All egress."
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

resource "aws_security_group" "database" {
  name        = local.security_group_names.postgres
  description = "RDS PostgreSQL inbound from backend only."
  vpc_id      = aws_vpc.main.id

  tags = merge(var.tags, {
    Name      = local.security_group_names.postgres
    FullName  = local.security_group_names.postgres
    Stack     = "network"
    Component = "database"
  })
}

resource "aws_vpc_security_group_ingress_rule" "database_from_backend" {
  security_group_id            = aws_security_group.database.id
  description                  = "PostgreSQL from backend SG."
  referenced_security_group_id = aws_security_group.backend.id
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
}

resource "aws_vpc_security_group_egress_rule" "database_all" {
  security_group_id = aws_security_group.database.id
  description       = "All egress."
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

resource "aws_security_group" "redis" {
  name        = local.security_group_names.cache
  description = "ElastiCache inbound from backend only."
  vpc_id      = aws_vpc.main.id

  tags = merge(var.tags, {
    Name      = local.security_group_names.cache
    FullName  = local.security_group_names.cache
    Stack     = "network"
    Component = "redis"
  })
}

resource "aws_vpc_security_group_ingress_rule" "redis_from_backend" {
  security_group_id            = aws_security_group.redis.id
  description                  = "Redis/Valkey from backend SG."
  referenced_security_group_id = aws_security_group.backend.id
  ip_protocol                  = "tcp"
  from_port                    = 6379
  to_port                      = 6379
}

resource "aws_vpc_security_group_egress_rule" "redis_all" {
  security_group_id = aws_security_group.redis.id
  description       = "All egress."
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}
