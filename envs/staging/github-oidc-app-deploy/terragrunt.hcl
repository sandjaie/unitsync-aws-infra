include "root" {
  path   = find_in_parent_folders("root.hcl")
  expose = true
}

locals {
  env_config = read_terragrunt_config(find_in_parent_folders("env.hcl"))
}

dependency "registry" {
  config_path = "../../shared/registry"

  mock_outputs = {
    repository_arn         = "arn:aws:ecr:ap-south-1:494506752611:repository/us-shared-ap-south-1-ecr-repository-backend-api-reg-01"
    migrate_repository_arn = "arn:aws:ecr:ap-south-1:494506752611:repository/us-shared-ap-south-1-ecr-repository-migrate-reg-01"
  }
}

dependency "backend_service" {
  config_path = "../backend-service"

  mock_outputs = {
    ecs_cluster_arn        = "arn:aws:ecs:ap-south-1:928747699841:cluster/us-stg-ap-south-1-ecs-cluster-main-reg-01"
    ecs_service_arn        = "arn:aws:ecs:ap-south-1:928747699841:service/us-stg-ap-south-1-ecs-cluster-main-reg-01/us-stg-ap-south-1-ecs-service-backend-api-reg-01"
    backend_task_family    = "us-stg-ap-south-1-ecs-task-backend-api-reg-01"
    flyway_task_family     = "us-stg-ap-south-1-ecs-task-flyway-migrate-reg-01"
    ecs_execution_role_arn = "arn:aws:iam::928747699841:role/us-stg-ap-south-1-iam-role-ecs-execution-reg-01"
    ecs_task_role_arn      = "arn:aws:iam::928747699841:role/us-stg-ap-south-1-iam-role-ecs-task-reg-01"
    backend_log_group_arn  = "arn:aws:logs:ap-south-1:928747699841:log-group:/ecs/us-stg-ap-south-1-backend-api"
  }
}

# Frontend stacks not applied yet (CloudFront account gate). When ready:
#   1. Uncomment the three dependency blocks below
#   2. Set enable_frontend_deploy = true
#   3. Wire frontend_bucket_names and cloudfront_distribution_arns from dependency outputs
# dependency "frontend_cac" {
#   config_path = "../frontend-cac"
#
#   mock_outputs = {
#     bucket_name      = "us-stg-ap-south-1-s3-cac-gbl-01"
#     distribution_arn = "arn:aws:cloudfront::928747699841:distribution/E123CACSTAGING"
#   }
# }
#
# dependency "frontend_platform" {
#   config_path = "../frontend-platform"
#
#   mock_outputs = {
#     bucket_name      = "us-stg-ap-south-1-s3-platform-admin-gbl-01"
#     distribution_arn = "arn:aws:cloudfront::928747699841:distribution/E123PLATSTAGING"
#   }
# }
#
# dependency "frontend_docs" {
#   config_path = "../frontend-docs"
#
#   mock_outputs = {
#     bucket_name      = "us-stg-ap-south-1-s3-docs-gbl-01"
#     distribution_arn = "arn:aws:cloudfront::928747699841:distribution/E123DOCSSTAGING"
#   }
# }

terraform {
  source = "${include.root.locals.module_source_prefix}/github-oidc-app-deploy${include.root.locals.module_source_suffix}"
}

inputs = merge(local.env_config.locals.common_inputs, {
  github_org         = "sandjaie"
  github_repo        = "UnitSync"
  github_environment = "staging"
  role_name          = "${local.env_config.locals.name_prefix}-iam-role-github-actions-app-deploy-reg-01"

  ecr_repository_arns = [
    dependency.registry.outputs.repository_arn,
    dependency.registry.outputs.migrate_repository_arn,
  ]

  ecs_cluster_arn        = dependency.backend_service.outputs.ecs_cluster_arn
  ecs_service_arn        = dependency.backend_service.outputs.ecs_service_arn
  backend_task_family    = dependency.backend_service.outputs.backend_task_family
  flyway_task_family     = dependency.backend_service.outputs.flyway_task_family
  ecs_execution_role_arn = dependency.backend_service.outputs.ecs_execution_role_arn
  ecs_task_role_arn      = dependency.backend_service.outputs.ecs_task_role_arn
  backend_log_group_arn  = dependency.backend_service.outputs.backend_log_group_arn

  # Set true after frontend stacks apply; uncomment frontend dependencies above
  # and wire bucket/distribution ARNs from dependency outputs.
  enable_frontend_deploy = false

  frontend_bucket_names        = []
  cloudfront_distribution_arns = []
})
