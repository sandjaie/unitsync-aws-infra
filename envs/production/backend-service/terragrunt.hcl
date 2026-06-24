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
    backend_subnet_ids = ["us-prod-ap-south-1-subnet-private-app-a-01", "us-prod-ap-south-1-subnet-private-app-b-01"]
    backend_sg_id      = "us-prod-ap-south-1-sec-grp-ecs-backend-reg-01"
  }
}

dependency "registry" {
  config_path = "../../shared/registry"

  mock_outputs = {
    repository_url = "000000000000.dkr.ecr.ap-south-1.amazonaws.com/us-shared-ap-south-1-ecr-repository-backend-api-reg-01"
  }
}

dependency "messaging" {
  config_path = "../messaging"

  mock_outputs = {
    queue_url = "https://sqs.ap-south-1.amazonaws.com/000000000000/us-prod-ap-south-1-sqs-whatsapp-outbound-reg-01"
    queue_arn = "arn:aws:sqs:ap-south-1:000000000000:us-prod-ap-south-1-sqs-whatsapp-outbound-reg-01"
  }
}

dependency "app_config" {
  config_path = "../app-config"

  mock_outputs = {
    runtime_secret_name     = "/us/prod/backend/runtime"
    config_parameter_prefix = "/us/prod/backend/config"
  }
}

dependency "ingress" {
  config_path = "../ingress"

  mock_outputs = {
    target_group_arn = "arn:aws:elasticloadbalancing:ap-south-1:000000000000:targetgroup/us-prod-api-tg-01/0000000000000000"
  }
}

dependency "postgres" {
  config_path = "../postgres"

  mock_outputs = {
    database_endpoint = "us-prod-ap-south-1-rds-postgres-core-reg-01.placeholder.local"
  }
}

dependency "cache" {
  config_path = "../cache"

  mock_outputs = {
    redis_endpoint = "us-prod-ap-south-1-elasticache-valkey-core-reg-01.placeholder.local"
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

terraform {
  source = "${include.root.locals.module_source_prefix}/backend-service${include.root.locals.module_source_suffix}"
}

inputs = merge(local.env_config.locals.common_inputs, {
  vpc_id                   = dependency.network.outputs.vpc_id
  backend_subnet_ids       = dependency.network.outputs.backend_subnet_ids
  fargate_assign_public_ip = local.env_config.locals.fargate_assign_public_ip
  backend_sg_id            = dependency.network.outputs.backend_sg_id
  target_group_arn         = dependency.ingress.outputs.target_group_arn
  repository_url           = dependency.registry.outputs.repository_url
  queue_url                = dependency.messaging.outputs.queue_url
  queue_arn                = dependency.messaging.outputs.queue_arn
  runtime_secret_name      = dependency.app_config.outputs.runtime_secret_name
  config_parameter_prefix  = dependency.app_config.outputs.config_parameter_prefix
  database_endpoint        = dependency.postgres.outputs.database_endpoint
  redis_endpoint           = dependency.cache.outputs.redis_endpoint
  media_bucket_name        = dependency.storage.outputs.media_bucket_name
  uploads_bucket_name      = dependency.storage.outputs.uploads_bucket_name
  reports_bucket_name      = dependency.storage.outputs.reports_bucket_name
})
