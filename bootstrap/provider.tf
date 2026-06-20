provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = var.project_prefix
      ProjectName = var.project_name
      Env         = var.env_slug
      Region      = var.aws_region
      ManagedBy   = "opentofu"
      Repo        = "unitsync-aws-infra"
    }
  }
}
