data "aws_caller_identity" "current" {}

data "aws_iam_openid_connect_provider" "github_actions" {
  url = "https://token.actions.githubusercontent.com"
}

data "aws_iam_policy_document" "github_actions_assume_role" {
  statement {
    sid     = "AllowGitHubActionsOidcAssumeRole"
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [data.aws_iam_openid_connect_provider.github_actions.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values = [
        "repo:${var.github_org}/${var.github_repo}:environment:${var.github_environment}",
      ]
    }
  }
}

resource "aws_iam_role" "this" {
  name               = var.role_name
  assume_role_policy = data.aws_iam_policy_document.github_actions_assume_role.json

  tags = merge(var.tags, {
    Name      = var.role_name
    FullName  = var.role_name
    Stack     = "cicd"
    Component = "github-app-deploy"
  })
}

data "aws_iam_policy_document" "app_deploy" {
  statement {
    sid    = "EcrAuth"
    effect = "Allow"
    actions = [
      "ecr:GetAuthorizationToken",
    ]
    resources = ["*"]
  }

  statement {
    sid    = "EcrPushPull"
    effect = "Allow"
    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:BatchGetImage",
      "ecr:CompleteLayerUpload",
      "ecr:DescribeImages",
      "ecr:GetDownloadUrlForLayer",
      "ecr:InitiateLayerUpload",
      "ecr:PutImage",
      "ecr:UploadLayerPart",
    ]
    resources = var.ecr_repository_arns
  }

  statement {
    sid    = "EcsRegisterTaskDefinition"
    effect = "Allow"
    actions = [
      "ecs:RegisterTaskDefinition",
      "ecs:DescribeTaskDefinition",
    ]
    resources = ["*"]
  }

  statement {
    sid    = "EcsUpdateBackendService"
    effect = "Allow"
    actions = [
      "ecs:UpdateService",
      "ecs:DescribeServices",
    ]
    resources = [var.ecs_service_arn]
  }

  statement {
    sid    = "EcsRunFlywayTask"
    effect = "Allow"
    actions = [
      "ecs:RunTask",
    ]
    resources = [
      var.ecs_cluster_arn,
      var.flyway_task_definition_arn_pattern,
    ]
  }

  statement {
    sid    = "EcsInspectFlywayTasks"
    effect = "Allow"
    actions = [
      "ecs:DescribeTasks",
      "ecs:ListTasks",
    ]
    resources = ["*"]

    condition {
      test     = "ArnEquals"
      variable = "ecs:cluster"
      values   = [var.ecs_cluster_arn]
    }
  }

  statement {
    sid    = "PassEcsTaskRoles"
    effect = "Allow"
    actions = [
      "iam:PassRole",
    ]
    resources = [
      var.ecs_execution_role_arn,
      var.ecs_task_role_arn,
    ]
    condition {
      test     = "StringEquals"
      variable = "iam:PassedToService"
      values   = ["ecs-tasks.amazonaws.com"]
    }
  }

  dynamic "statement" {
    for_each = var.enable_frontend_deploy && length(var.frontend_bucket_object_arns) > 0 ? [1] : []

    content {
      sid    = "FrontendBucketDeploy"
      effect = "Allow"
      actions = [
        "s3:DeleteObject",
        "s3:ListBucket",
        "s3:PutObject",
      ]
      resources = var.frontend_bucket_object_arns
    }
  }

  dynamic "statement" {
    for_each = var.enable_frontend_deploy && length(var.cloudfront_distribution_arns) > 0 ? [1] : []

    content {
      sid    = "CloudFrontInvalidate"
      effect = "Allow"
      actions = [
        "cloudfront:CreateInvalidation",
      ]
      resources = var.cloudfront_distribution_arns
    }
  }

  statement {
    sid    = "BackendDeployLogs"
    effect = "Allow"
    actions = [
      "logs:FilterLogEvents",
      "logs:GetLogEvents",
    ]
    resources = [
      var.backend_log_group_arn,
      "${var.backend_log_group_arn}:*",
    ]
  }
}

resource "aws_iam_role_policy" "app_deploy" {
  name   = "${var.role_name}-app-deploy"
  role   = aws_iam_role.this.id
  policy = data.aws_iam_policy_document.app_deploy.json
}
