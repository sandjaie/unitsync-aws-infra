provider "aws" {
  alias  = "cloudfront"
  region = var.cloudfront_certificate_region

  default_tags {
    tags = merge(var.tags, {
      Project     = var.project_prefix
      ProjectName = var.project_name
      Env         = var.env_slug
      Environment = var.env
      Region      = var.cloudfront_certificate_region
      ManagedBy   = "opentofu"
    })
  }
}
