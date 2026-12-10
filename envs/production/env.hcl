locals {
  env        = "production"
  env_slug   = "prod"
  module_ref = "infra-v0.1.0"
  aws_region = "ap-south-1"

  project_prefix    = "us"
  project_name      = "UnitSync"
  name_prefix       = "${local.project_prefix}-${local.env_slug}-${local.aws_region}"
  state_bucket_name = "${local.project_prefix}-tfstate-${local.env_slug}-${local.aws_region}-reg-01"

  # Production should use immutable git tags. Do not apply production until this is intentionally promoted.
  use_local_modules_default = false

  domain_name     = "unitsync.one"
  api_domain_name = "api.unitsync.one"
  # CAC is multi-tenant. Tenant communities use hostnames such as
  # greenvalley.app.unitsync.one and lakepark.app.unitsync.one.
  cac_domain_name   = "*.app.unitsync.one"
  admin_domain_name = "platform.unitsync.one"
  docs_domain_name  = "docs-site.unitsync.one"

  route53_hosted_zone_id = get_env("UNITSYNC_ROUTE53_ZONE_ID")
  shared_dns_aws_profile = "unitsync-shared-admin"

  network_cidr = "10.20.0.0/16"
  az_count     = 2

  # Production keeps ECS tasks in private app subnets. NAT is the default
  # egress choice because the backend also calls public third-party APIs.
  fargate_subnet_tier      = "private"
  fargate_assign_public_ip = false
  enable_execute_command   = false
  enable_nat_gateway       = true
  enable_vpc_endpoints     = false
  vpc_endpoint_services    = []

  cloudfront_certificate_region = "us-east-1"
  alb_certificate_region        = local.aws_region
  backend_image_tag             = "bootstrap-placeholder"
  # Tag of the dedicated migrator image (Flyway CLI + this release's SQL
  # migrations) in the shared "migrate" ECR repository. Must be bumped
  # alongside backend_image_tag whenever a release changes the schema.
  flyway_image_tag = "bootstrap-placeholder"

  # Production Postgres has not been applied yet. First apply MUST use major 18
  # (prefer the latest RDS-supported 18.x in ap-south-1; currently 18.4).
  # The rds module rejects production engine_version with major < 18.
  postgres_engine_version = "18.4"

  extra_tags = {
    Environment = local.env
  }

  common_inputs = {
    env            = local.env
    env_slug       = local.env_slug
    aws_region     = local.aws_region
    project_prefix = local.project_prefix
    project_name   = local.project_name
    name_prefix    = local.name_prefix
    tags           = local.extra_tags
  }
}
