locals {
  env        = "staging"
  env_slug   = "stg"
  module_ref = "infra-v0.1.0"
  aws_region = "ap-south-1"

  project_prefix    = "us"
  project_name      = "UnitSync"
  name_prefix       = "${local.project_prefix}-${local.env_slug}-${local.aws_region}"
  state_bucket_name = "${local.project_prefix}-tfstate-${local.env_slug}-${local.aws_region}-reg-01"

  # Staging is the first apply target while modules are being built locally.
  use_local_modules_default = true

  domain_name     = "stg.unitsync.one"
  api_domain_name = "api.stg.unitsync.one"
  # CAC is multi-tenant. Tenant communities use hostnames such as
  # greenvalley.stg.unitsync.one and lakepark.stg.unitsync.one.
  cac_domain_name   = "*.stg.unitsync.one"
  admin_domain_name = "platform.stg.unitsync.one"
  docs_domain_name  = "docs-site.stg.unitsync.one"

  # Shared-account Route 53 hosted zone for unitsync.one (see certificates README).
  route53_hosted_zone_id = get_env("UNITSYNC_ROUTE53_ZONE_ID")
  shared_dns_aws_profile = "unitsync-shared-admin"

  network_cidr = "10.10.0.0/16"
  az_count     = 2

  # Staging keeps ECS tasks in public app subnets to avoid NAT Gateway cost.
  # The backend security group must allow inbound traffic only from the ALB.
  fargate_subnet_tier      = "public"
  fargate_assign_public_ip = true
  enable_execute_command   = true
  enable_nat_gateway       = false
  enable_vpc_endpoints     = false
  vpc_endpoint_services    = []

  cloudfront_certificate_region = "us-east-1"
  alb_certificate_region        = local.aws_region
  backend_image_tag             = "develop-45d504b"
  # Tag of the dedicated migrator image (Flyway CLI + this release's SQL
  # migrations) in the shared "migrate" ECR repository. Must be bumped
  # alongside backend_image_tag whenever a release changes the schema.
  flyway_image_tag = "flyway-v0294-30a27d45"

  # Pin staging RDS to major 16 (live is currently 16.13). Do not bump this
  # without an intentional staging major-version upgrade plan.
  postgres_engine_version = "16"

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
