provider "aws" {
  alias   = "shared_dns"
  region  = var.aws_region
  profile = var.shared_dns_aws_profile

  default_tags {
    tags = merge(var.tags, {
      Project     = var.project_prefix
      ProjectName = var.project_name
      Env         = var.env_slug
      Environment = var.env
      Region      = var.aws_region
      ManagedBy   = "opentofu"
    })
  }
}
