locals {
  cluster_name = "${var.name_prefix}-ecs-cluster-main-reg-01"
  service_name = "${var.name_prefix}-ecs-service-backend-api-reg-01"
  task_family  = "${var.name_prefix}-ecs-task-backend-api-reg-01"
  network_mode = var.assign_public_ip ? "public-subnet-public-ip" : "private-subnet"

  runtime_secret_name     = var.runtime_secret_name
  config_parameter_prefix = var.config_parameter_prefix

  # Readable names for the runtime components.
  flyway_task_family  = "${var.name_prefix}-ecs-task-flyway-migrate-reg-01"
  execution_role_name = "${var.name_prefix}-iam-role-ecs-execution-reg-01"
  task_role_name      = "${var.name_prefix}-iam-role-ecs-task-reg-01"
  backend_log_group   = "/ecs/${var.name_prefix}-backend-api"
  flyway_log_group    = "/ecs/${var.name_prefix}-flyway-migrate"
  backend_container   = "backend-api"
  flyway_container    = "flyway-migrate"
  backend_image       = "${var.repository_url}:${var.image_tag}"

  # Construct the runtime secret ARN from its name so the agent and the task role
  # can read it. The :* suffix matches the random 6-char id Secrets Manager
  # appends to the secret ARN at create time.
  runtime_secret_arn = "arn:aws:secretsmanager:${var.aws_region}:*:secret:${var.runtime_secret_name}-*"

  # Base ARN (no random suffix) used to build container `secrets` valueFrom
  # references of the form <arn>:<JSON-KEY>::. The deploy step resolves the real
  # suffixed ARN; this keeps the task definition shape correct in IaC.
  runtime_secret_value_from = "arn:aws:secretsmanager:${var.aws_region}:*:secret:${var.runtime_secret_name}"

  # SSM config parameters the backend reads at start. The agent injects these as
  # env vars; the task role can also fetch them at runtime.
  config_parameter_arns = "arn:aws:ssm:${var.aws_region}:*:parameter${var.config_parameter_prefix}/*"

  # S3 bucket ARNs (bucket + objects) for the three application buckets.
  bucket_arns = [
    "arn:aws:s3:::${var.media_bucket_name}",
    "arn:aws:s3:::${var.uploads_bucket_name}",
    "arn:aws:s3:::${var.reports_bucket_name}",
  ]
  bucket_object_arns = [
    "arn:aws:s3:::${var.media_bucket_name}/*",
    "arn:aws:s3:::${var.uploads_bucket_name}/*",
    "arn:aws:s3:::${var.reports_bucket_name}/*",
  ]
}

# --------------------------------------------------------------------------- #
# ECS cluster
# --------------------------------------------------------------------------- #

resource "aws_ecs_cluster" "this" {
  name = local.cluster_name

  setting {
    name  = "containerInsights"
    value = "enabled"
  }

  tags = merge(var.tags, {
    Name      = local.cluster_name
    FullName  = local.cluster_name
    Stack     = "backend-service"
    Component = "ecs-cluster"
  })
}

# --------------------------------------------------------------------------- #
# CloudWatch log groups
# --------------------------------------------------------------------------- #

resource "aws_cloudwatch_log_group" "backend" {
  name              = local.backend_log_group
  retention_in_days = 30

  tags = merge(var.tags, {
    Name      = "${var.name_prefix}-log-group-backend-api-reg-01"
    FullName  = "${var.name_prefix}-log-group-backend-api-reg-01"
    Stack     = "backend-service"
    Component = "log-group"
  })
}

resource "aws_cloudwatch_log_group" "flyway" {
  name              = local.flyway_log_group
  retention_in_days = 30

  tags = merge(var.tags, {
    Name      = "${var.name_prefix}-log-group-flyway-migrate-reg-01"
    FullName  = "${var.name_prefix}-log-group-flyway-migrate-reg-01"
    Stack     = "backend-service"
    Component = "log-group"
  })
}

# --------------------------------------------------------------------------- #
# IAM: assume-role trust shared by both roles (ECS tasks)
# --------------------------------------------------------------------------- #

data "aws_iam_policy_document" "ecs_tasks_assume" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ecs-tasks.amazonaws.com"]
    }
  }
}

# --------------------------------------------------------------------------- #
# IAM: execution role
# Used by the ECS agent to pull the image, write logs, and fetch the runtime
# secret / SSM config so it can inject env vars before the container starts.
# --------------------------------------------------------------------------- #

resource "aws_iam_role" "execution" {
  name               = local.execution_role_name
  assume_role_policy = data.aws_iam_policy_document.ecs_tasks_assume.json

  tags = merge(var.tags, {
    Name      = local.execution_role_name
    FullName  = local.execution_role_name
    Stack     = "backend-service"
    Component = "iam-role"
  })
}

# AWS-managed base policy: ECR pull + CloudWatch Logs for the agent.
resource "aws_iam_role_policy_attachment" "execution_managed" {
  role       = aws_iam_role.execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# Inline policy: read the runtime secret and SSM config so the agent can inject
# env at task start.
data "aws_iam_policy_document" "execution_inline" {
  statement {
    sid       = "ReadRuntimeSecret"
    effect    = "Allow"
    actions   = ["secretsmanager:GetSecretValue"]
    resources = [local.runtime_secret_arn]
  }

  statement {
    sid    = "ReadConfigParameters"
    effect = "Allow"
    actions = [
      "ssm:GetParameters",
      "ssm:GetParametersByPath",
    ]
    resources = [local.config_parameter_arns]
  }
}

resource "aws_iam_role_policy" "execution_inline" {
  name   = "${var.name_prefix}-iam-policy-ecs-execution-reg-01"
  role   = aws_iam_role.execution.id
  policy = data.aws_iam_policy_document.execution_inline.json
}

# --------------------------------------------------------------------------- #
# IAM: task role (application runtime, least privilege per decisions §9)
# --------------------------------------------------------------------------- #

resource "aws_iam_role" "task" {
  name               = local.task_role_name
  assume_role_policy = data.aws_iam_policy_document.ecs_tasks_assume.json

  tags = merge(var.tags, {
    Name      = local.task_role_name
    FullName  = local.task_role_name
    Stack     = "backend-service"
    Component = "iam-role"
  })
}

data "aws_iam_policy_document" "task_inline" {
  # S3 read/write on the three application buckets.
  statement {
    sid    = "S3Objects"
    effect = "Allow"
    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject",
    ]
    resources = local.bucket_object_arns
  }

  statement {
    sid       = "S3List"
    effect    = "Allow"
    actions   = ["s3:ListBucket"]
    resources = local.bucket_arns
  }

  # Read the runtime secret directly (in addition to env injection).
  statement {
    sid       = "ReadRuntimeSecret"
    effect    = "Allow"
    actions   = ["secretsmanager:GetSecretValue"]
    resources = [local.runtime_secret_arn]
  }

  # Read SSM config parameters under the backend config prefix.
  statement {
    sid    = "ReadConfigParameters"
    effect = "Allow"
    actions = [
      "ssm:GetParameters",
      "ssm:GetParametersByPath",
    ]
    resources = [local.config_parameter_arns]
  }

  # Send to the outbound WhatsApp queue (inert today, granted for readiness).
  statement {
    sid    = "SqsSend"
    effect = "Allow"
    actions = [
      "sqs:SendMessage",
      "sqs:GetQueueAttributes",
    ]
    resources = [var.queue_arn]
  }

  # Write application logs to the backend log group and its streams.
  statement {
    sid    = "CloudWatchLogs"
    effect = "Allow"
    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents",
    ]
    resources = [
      aws_cloudwatch_log_group.backend.arn,
      "${aws_cloudwatch_log_group.backend.arn}:*",
    ]
  }
}

resource "aws_iam_role_policy" "task_inline" {
  name   = "${var.name_prefix}-iam-policy-ecs-task-reg-01"
  role   = aws_iam_role.task.id
  policy = data.aws_iam_policy_document.task_inline.json
}

# --------------------------------------------------------------------------- #
# Backend task definition + service (always-on, decisions §9)
# --------------------------------------------------------------------------- #

resource "aws_ecs_task_definition" "backend" {
  family                   = local.task_family
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = var.task_cpu
  memory                   = var.task_memory
  execution_role_arn       = aws_iam_role.execution.arn
  task_role_arn            = aws_iam_role.task.arn

  container_definitions = jsonencode([
    {
      name      = local.backend_container
      image     = local.backend_image
      essential = true

      portMappings = [
        {
          containerPort = var.container_port
          hostPort      = var.container_port
          protocol      = "tcp"
        },
      ]

      # Representative secret keys mapped straight from the runtime secret. The
      # deploy step composes DATABASE_URL into the secret (decision G1).
      secrets = [
        {
          name      = "DATABASE_URL"
          valueFrom = "${local.runtime_secret_value_from}:DATABASE_URL::"
        },
        {
          name      = "SESSION_SECRET"
          valueFrom = "${local.runtime_secret_value_from}:SESSION_SECRET::"
        },
      ]

      # Representative non-secret config refs (the agent also injects the full
      # set from the SSM config prefix at task start).
      environment = [
        {
          name  = "NODE_ENV"
          value = "production"
        },
        {
          name  = "AWS_REGION"
          value = var.aws_region
        },
      ]

      healthCheck = {
        command     = ["CMD-SHELL", "wget -q -O - http://localhost:${var.container_port}/healthz || exit 1"]
        interval    = 30
        timeout     = 5
        retries     = 3
        startPeriod = 60
      }

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.backend.name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "backend"
        }
      }
    },
  ])

  tags = merge(var.tags, {
    Name      = local.task_family
    FullName  = local.task_family
    Stack     = "backend-service"
    Component = "ecs-task"
  })
}

resource "aws_ecs_service" "backend" {
  name            = local.service_name
  cluster         = aws_ecs_cluster.this.id
  task_definition = aws_ecs_task_definition.backend.arn
  desired_count   = var.desired_count
  launch_type     = "FARGATE"

  health_check_grace_period_seconds = var.health_check_grace_period_seconds

  network_configuration {
    subnets          = var.backend_subnet_ids
    assign_public_ip = var.assign_public_ip
    security_groups  = [var.security_group_id]
  }

  load_balancer {
    target_group_arn = var.target_group_arn
    container_name   = local.backend_container
    container_port   = var.container_port
  }

  tags = merge(var.tags, {
    Name      = local.service_name
    FullName  = local.service_name
    Stack     = "backend-service"
    Component = "ecs-service"
  })
}

# --------------------------------------------------------------------------- #
# Flyway one-shot migration task (decisions §10, G5)
#
# This task definition is NOT backed by a service. The runbook invokes it as a
# one-shot RunTask against RDS BEFORE the backend service takes traffic; backend
# rollout is gated on a successful Flyway `migrate`. It reuses the execution and
# task roles defined above.
# --------------------------------------------------------------------------- #

resource "aws_ecs_task_definition" "flyway" {
  family                   = local.flyway_task_family
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = var.task_cpu
  memory                   = var.task_memory
  execution_role_arn       = aws_iam_role.execution.arn
  task_role_arn            = aws_iam_role.task.arn

  container_definitions = jsonencode([
    {
      name      = local.flyway_container
      image     = var.flyway_image
      essential = true

      # Run migrations against RDS. The JDBC URL targets the database endpoint;
      # the DB user/password are injected from the runtime secret.
      command = [
        "-url=jdbc:postgresql://${var.database_endpoint}:5432/unitsync?sslmode=require",
        "-user=app",
        "migrate",
      ]

      secrets = [
        {
          name      = "FLYWAY_PASSWORD"
          valueFrom = "${local.runtime_secret_value_from}:PG_PASSWORD::"
        },
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.flyway.name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "flyway"
        }
      }
    },
  ])

  tags = merge(var.tags, {
    Name      = local.flyway_task_family
    FullName  = local.flyway_task_family
    Stack     = "backend-service"
    Component = "ecs-task"
  })
}
