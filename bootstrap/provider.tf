provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = var.project_prefix
      ProjectName = var.project_name
      Env         = var.env_slug
      Environment = local.environment
      Region      = var.aws_region
      NamePrefix  = local.name_prefix
      ManagedBy   = "opentofu"
      Repo        = "unitsync-aws-infra"
      Stack       = "bootstrap"
    }
  }
}
