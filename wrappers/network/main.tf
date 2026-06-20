module "network" {
  source = "${path.module}/../../modules/network"

  env            = var.env
  env_slug       = var.env_slug
  aws_region     = var.aws_region
  project_prefix = var.project_prefix
  project_name   = var.project_name
  name_prefix    = var.name_prefix
  tags           = var.tags
  cidr_block     = var.cidr_block
  az_count       = var.az_count

  fargate_subnet_tier   = var.fargate_subnet_tier
  enable_nat_gateway    = var.enable_nat_gateway
  enable_vpc_endpoints  = var.enable_vpc_endpoints
  vpc_endpoint_services = var.vpc_endpoint_services
}
