locals {
  vpc_name = "${var.name_prefix}-vpc-main-reg-01"

  public_subnet_names = {
    a = "${var.name_prefix}-subnet-public-a-01"
    b = "${var.name_prefix}-subnet-public-b-01"
  }

  private_app_subnet_names = {
    a = "${var.name_prefix}-subnet-private-app-a-01"
    b = "${var.name_prefix}-subnet-private-app-b-01"
  }

  private_data_subnet_names = {
    a = "${var.name_prefix}-subnet-private-data-a-01"
    b = "${var.name_prefix}-subnet-private-data-b-01"
  }

  security_group_names = {
    alb      = "${var.name_prefix}-sec-grp-alb-public-reg-01"
    backend  = "${var.name_prefix}-sec-grp-ecs-backend-reg-01"
    postgres = "${var.name_prefix}-sec-grp-rds-postgres-reg-01"
    cache    = "${var.name_prefix}-sec-grp-cache-core-reg-01"
  }

  backend_subnet_tier = var.fargate_subnet_tier
  egress_mode         = var.enable_nat_gateway ? "nat-gateway" : var.enable_vpc_endpoints ? "vpc-endpoints" : "public-ip"
}
