include "root" {
  path   = find_in_parent_folders("root.hcl")
  expose = true
}

locals {
  env_config = read_terragrunt_config(find_in_parent_folders("env.hcl"))
}

dependency "network" {
  config_path = "../network"

  mock_outputs = {
    vpc_id             = "us-prod-ap-south-1-vpc-main-reg-01"
    public_subnet_ids  = ["us-prod-ap-south-1-subnet-public-a-01", "us-prod-ap-south-1-subnet-public-b-01"]
    private_subnet_ids = ["us-prod-ap-south-1-subnet-private-app-a-01", "us-prod-ap-south-1-subnet-private-app-b-01"]
    backend_subnet_ids = ["us-prod-ap-south-1-subnet-private-app-a-01", "us-prod-ap-south-1-subnet-private-app-b-01"]
    alb_sg_id          = "us-prod-ap-south-1-sec-grp-alb-public-reg-01"
    backend_sg_id      = "us-prod-ap-south-1-sec-grp-ecs-backend-reg-01"
  }
}

dependency "data" {
  config_path = "../data"

  mock_outputs = {
    database_endpoint = "us-prod-ap-south-1-rds-postgres-core-reg-01.placeholder.local"
    redis_endpoint    = "us-prod-ap-south-1-elasticache-valkey-core-reg-01.placeholder.local"
  }
}

dependency "storage" {
  config_path = "../storage"

  mock_outputs = {
    media_bucket_name   = "us-prod-ap-south-1-s3-media-reg-01"
    uploads_bucket_name = "us-prod-ap-south-1-s3-uploads-reg-01"
    reports_bucket_name = "us-prod-ap-south-1-s3-reports-reg-01"
  }
}

dependency "certificates" {
  config_path = "../certificates"

  mock_outputs = {
    api_certificate_arn = "arn:aws:acm:ap-south-1:000000000000:certificate/us-prod-api-placeholder"
  }
}

terraform {
  source = "${include.root.locals.module_source_prefix}/compute${include.root.locals.module_source_suffix}"
}

inputs = merge(local.env_config.locals.common_inputs, {
  api_domain_name          = local.env_config.locals.api_domain_name
  vpc_id                   = dependency.network.outputs.vpc_id
  public_subnet_ids        = dependency.network.outputs.public_subnet_ids
  backend_subnet_ids       = dependency.network.outputs.backend_subnet_ids
  fargate_assign_public_ip = local.env_config.locals.fargate_assign_public_ip
  alb_sg_id                = dependency.network.outputs.alb_sg_id
  backend_sg_id            = dependency.network.outputs.backend_sg_id
  api_certificate_arn      = dependency.certificates.outputs.api_certificate_arn
  database_endpoint        = dependency.data.outputs.database_endpoint
  redis_endpoint           = dependency.data.outputs.redis_endpoint
  media_bucket_name        = dependency.storage.outputs.media_bucket_name
  uploads_bucket_name      = dependency.storage.outputs.uploads_bucket_name
  reports_bucket_name      = dependency.storage.outputs.reports_bucket_name
})
