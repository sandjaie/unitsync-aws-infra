locals {
  # One map drives both registries: the backend application image and the
  # Flyway migration image (decision G5). Each tag in the migrate repository
  # is a dedicated, versioned artifact bundling the Flyway CLI plus this
  # release's SQL migration files, independent of the backend app image.
  repositories = {
    backend-api = {
      component = "backend-api"
    }
    migrate = {
      component = "migrate"
    }
  }
}

# Shared image registries. Mutable tags so CI/uct can retag the same name
# (e.g. branch or env pointers) on each push; scan-on-push remains on.
#trivy:ignore:AWS-0031 Mutable tags are an explicit day-one build ergonomics decision; pin deploys by digest when immutability is required.
resource "aws_ecr_repository" "this" {
  for_each = local.repositories

  name                 = "${var.name_prefix}-ecr-repository-${each.key}-reg-01"
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "AES256"
  }

  tags = merge(var.tags, {
    Name      = "${var.name_prefix}-ecr-repository-${each.key}-reg-01"
    FullName  = "${var.name_prefix}-ecr-repository-${each.key}-reg-01"
    Stack     = "registry"
    Component = each.value.component
  })
}

# Reclaim storage: drop untagged images after 14 days and cap tagged history.
resource "aws_ecr_lifecycle_policy" "this" {
  for_each = local.repositories

  repository = aws_ecr_repository.this[each.key].name

  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Expire untagged images after 14 days"
        selection = {
          tagStatus   = "untagged"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = 14
        }
        action = {
          type = "expire"
        }
      },
      {
        rulePriority = 2
        description  = "Keep only the last 20 tagged images"
        selection = {
          tagStatus      = "tagged"
          tagPatternList = ["*"]
          countType      = "imageCountMoreThan"
          countNumber    = 20
        }
        action = {
          type = "expire"
        }
      }
    ]
  })
}

# Cross-account workload access (ECS pull + CI push). Skipped entirely when no
# accounts are configured so an empty list never produces an invalid policy.
resource "aws_ecr_repository_policy" "cross_account_pull" {
  for_each = length(var.pull_account_ids) > 0 ? local.repositories : {}

  repository = aws_ecr_repository.this[each.key].name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowCrossAccountWorkloadAccess"
        Effect = "Allow"
        Principal = {
          AWS = [for id in var.pull_account_ids : "arn:aws:iam::${id}:root"]
        }
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:BatchGetImage",
          "ecr:CompleteLayerUpload",
          "ecr:DescribeImages",
          "ecr:GetDownloadUrlForLayer",
          "ecr:InitiateLayerUpload",
          "ecr:PutImage",
          "ecr:UploadLayerPart",
        ]
      }
    ]
  })
}
