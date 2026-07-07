locals {
  cluster_name = "${var.name_prefix}-ecs-cluster-main-reg-01"
  service_name = "${var.name_prefix}-ecs-service-backend-api-reg-01"
  task_family  = "${var.name_prefix}-ecs-task-backend-api-reg-01"
  network_mode = var.assign_public_ip ? "public-subnet-public-ip" : "private-subnet"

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

  # Codex PR#3 (P1, valid): the previous default (`flyway/flyway:10`) was the
  # stock public image with no SQL files, so `migrate` silently succeeded
  # without applying any schema changes. Use a dedicated, versioned migrator
  # image (Flyway CLI + this release's SQL migrations) from its own ECR repo.
  flyway_image = "${var.migrate_repository_url}:${var.flyway_image_tag}"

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

  # Codex PR#3 (P1, valid): SSM/IAM grants do not inject env vars — the task
  # definition must declare them. Fixed in 30db989.
  # Infra-derived and boot-critical values only. App defaults (LOG_LEVEL, PORT,
  # EMAIL_*, SMS_*, timeouts, SENTRY_*, storage modes) and must-not-be-set
  # dev-route flags are intentionally omitted — core-confirmed the app defaults
  # are correct and absent = off for §14.8 flags.
  generated_environment = {
    NODE_ENV                 = "production"
    UNITSYNC_ENV             = var.env
    BASE_DOMAIN              = var.base_domain
    API_PUBLIC_BASE_URL      = var.api_public_base_url
    PLATFORM_ADMIN_ORIGIN    = var.platform_admin_origin
    MULTI_SOCIETY_HOSTING    = "true"
    DNS_PROVISIONING_ENABLED = "false"
    AWS_REGION               = var.aws_region
    REDIS_HOST               = var.redis_endpoint
    REDIS_PORT               = "6379"
    REDIS_TLS                = "true"
    REDIS_CA_CERT_PATH       = ""
    # Empty = unverified TLS to RDS (sslmode=require encrypts but does not
    # verify the server cert in node-postgres). Core-confirmed acceptable for
    # staging; set to the mounted RDS global CA bundle path before prod.
    PG_CA_CERT_PATH            = ""
    MEDIA_BUCKET               = var.media_bucket_name
    BULK_UPLOAD_UPLOADS_BUCKET = var.uploads_bucket_name
    BULK_UPLOAD_REPORTS_BUCKET = var.reports_bucket_name
  }

  ssm_config_secret_entries = [
    for key, parameter_name in var.config_parameter_names : {
      name      = key
      valueFrom = parameter_name
    }
    if !contains(keys(local.generated_environment), key)
  ]

  dead_ssm_config_parameter_keys = [
    for key in keys(var.config_parameter_names) : key
    if contains(keys(local.generated_environment), key)
  ]
}

# Guard-rail (decisions §7): a config_parameter_names key that duplicates a
# generated_environment key would never actually be read by the container —
# the ssm_config_secret_entries filter above silently drops it. Fail loudly
# here instead of leaving an inert/misleading SSM parameter in place (this is
# exactly the bug found and fixed on 2026-07-01).
check "no_dead_ssm_config_parameters" {
  assert {
    condition     = length(local.dead_ssm_config_parameter_keys) == 0
    error_message = "config_parameter_names contains key(s) already provided directly via generated_environment, so their SSM parameters would never be read by the container: ${join(", ", local.dead_ssm_config_parameter_keys)}. Remove them from modules/secrets' config_parameter_keys instead (see docs/design/aws-staging-decisions.md §7)."
  }
}

# --------------------------------------------------------------------------- #
# ECS cluster
# --------------------------------------------------------------------------- #

resource "aws_ecs_cluster" "this" {
  name = local.cluster_name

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
# Used by the ECS agent to pull the image, write logs, and fetch Secrets Manager
# / SSM values so it can inject env vars before the container starts.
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
    sid     = "ReadRuntimeSecret"
    effect  = "Allow"
    actions = ["secretsmanager:GetSecretValue"]
    resources = [
      var.runtime_secret_arn,
      var.database_url_secret_arn,
      var.database_password_secret_arn,
      var.redis_auth_token_secret_arn,
    ]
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

  # Read service secrets directly if the application needs AWS SDK access.
  statement {
    sid     = "ReadRuntimeSecret"
    effect  = "Allow"
    actions = ["secretsmanager:GetSecretValue"]
    resources = [
      var.runtime_secret_arn,
      var.database_url_secret_arn,
      var.database_password_secret_arn,
      var.redis_auth_token_secret_arn,
    ]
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

  # ECS Exec (SSM session channels). ssmmessages actions cannot be resource-scoped.
  statement {
    sid    = "EcsExec"
    effect = "Allow"
    actions = [
      "ssmmessages:CreateControlChannel",
      "ssmmessages:CreateDataChannel",
      "ssmmessages:OpenControlChannel",
      "ssmmessages:OpenDataChannel",
    ]
    resources = ["*"]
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

      # App reads all secrets via process.env (no Secrets Manager SDK at boot).
      # Runtime JSON keys and REDIS_PASSWORD from the cache auth-token secret.
      secrets = concat([
        {
          name      = "DATABASE_URL"
          valueFrom = var.database_url_secret_arn
        },
        {
          name      = "WHATSAPP_APP_SECRET"
          valueFrom = "${var.runtime_secret_arn}:WHATSAPP_APP_SECRET::"
        },
        {
          name      = "WHATSAPP_VERIFY_TOKEN"
          valueFrom = "${var.runtime_secret_arn}:WHATSAPP_VERIFY_TOKEN::"
        },
        {
          name      = "WHATSAPP_ACCESS_TOKEN"
          valueFrom = "${var.runtime_secret_arn}:WHATSAPP_ACCESS_TOKEN::"
        },
        {
          name      = "WHATSAPP_APP_ID"
          valueFrom = "${var.runtime_secret_arn}:WHATSAPP_APP_ID::"
        },
        {
          name      = "WHATSAPP_BUSINESS_ACCOUNT_ID"
          valueFrom = "${var.runtime_secret_arn}:WHATSAPP_BUSINESS_ACCOUNT_ID::"
        },
        {
          name      = "WHATSAPP_PHONE_NUMBER_ID"
          valueFrom = "${var.runtime_secret_arn}:WHATSAPP_PHONE_NUMBER_ID::"
        },
        {
          name      = "PLATFORM_TOTP_ENCRYPTION_KEY"
          valueFrom = "${var.runtime_secret_arn}:PLATFORM_TOTP_ENCRYPTION_KEY::"
        },
        {
          name      = "INTERNAL_OPS_TOKEN"
          valueFrom = "${var.runtime_secret_arn}:INTERNAL_OPS_TOKEN::"
        },
        {
          name      = "REDIS_PASSWORD"
          valueFrom = var.redis_auth_token_secret_arn
        },
      ], local.ssm_config_secret_entries)

      # Non-secret config values this stack can generate from dependency outputs.
      environment = [
        for key, value in local.generated_environment : {
          name  = key
          value = value
        }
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

  lifecycle {
    # The image tag is a release pointer owned by the UnitSync app repo deploy
    # pipeline (Epic 62 Phase B), which registers new revisions on every deploy.
    # Terraform owns the task-def shape (cpu/mem, secrets, roles, log config),
    # not the running image. Without this, terragrunt apply reverts the deployed
    # revision to the seed tag from env.hcl.
    ignore_changes = [container_definitions]
  }
}

resource "aws_ecs_service" "backend" {
  name                   = local.service_name
  cluster                = aws_ecs_cluster.this.id
  task_definition        = aws_ecs_task_definition.backend.arn
  desired_count          = var.desired_count
  launch_type            = "FARGATE"
  enable_execute_command = var.enable_execute_command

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

  # Codex PR#3 (P1, valid): the Flyway task definition and this service were
  # both created in the same apply, so the documented "migrate before traffic"
  # runbook step (decision G5) could not actually run first. Gate the service
  # on a successful migration run instead of relying on operator sequencing.
  depends_on = [null_resource.flyway_migrate]

  lifecycle {
    # Codex PR#11 (P2): ignore_changes on the task definition alone does not
    # stop apply from resetting the service pointer after CI registers a new
    # revision and updates the service. The deploy pipeline owns the running
    # task definition revision; Terraform owns everything else on the service.
    ignore_changes = [task_definition]
  }
}

# One-shot RunTask + wait, executed during `tofu apply` against the freshly
# registered Flyway task definition. Re-runs only when the task definition
# changes (new flyway_image_tag, command, etc.) so an unrelated change to the
# backend service does not re-run migrations. Requires the `aws` CLI and ECS
# RunTask/DescribeTasks/PassRole permissions in the apply-time credentials.
resource "null_resource" "flyway_migrate" {
  triggers = {
    task_definition_arn = aws_ecs_task_definition.flyway.arn
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -euo pipefail

      TASK_ARN=$(aws ecs run-task \
        --region "${var.aws_region}" \
        --cluster "${aws_ecs_cluster.this.name}" \
        --task-definition "${aws_ecs_task_definition.flyway.arn}" \
        --launch-type FARGATE \
        --network-configuration "awsvpcConfiguration={subnets=[${join(",", var.backend_subnet_ids)}],securityGroups=[${var.security_group_id}],assignPublicIp=${var.assign_public_ip ? "ENABLED" : "DISABLED"}}" \
        --query 'tasks[0].taskArn' --output text)

      if [ -z "$TASK_ARN" ] || [ "$TASK_ARN" = "None" ]; then
        echo "Failed to start the Flyway migration task" >&2
        exit 1
      fi
      echo "Started Flyway migration task: $TASK_ARN"

      aws ecs wait tasks-stopped \
        --region "${var.aws_region}" \
        --cluster "${aws_ecs_cluster.this.name}" \
        --tasks "$TASK_ARN"

      EXIT_CODE=$(aws ecs describe-tasks \
        --region "${var.aws_region}" \
        --cluster "${aws_ecs_cluster.this.name}" \
        --tasks "$TASK_ARN" \
        --query 'tasks[0].containers[0].exitCode' --output text)

      if [ "$EXIT_CODE" != "0" ]; then
        echo "Flyway migration failed (container exit code $EXIT_CODE); see CloudWatch Logs at ${aws_cloudwatch_log_group.flyway.name}" >&2
        exit 1
      fi
      echo "Flyway migration completed successfully."
    EOT
  }

  depends_on = [
    aws_ecs_task_definition.flyway,
    aws_iam_role_policy.execution_inline,
    aws_iam_role_policy.task_inline,
  ]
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
      image     = local.flyway_image
      essential = true

      # Run migrations against RDS. The JDBC URL targets the database endpoint;
      # the DB password is injected from the RDS managed master user secret.
      command = [
        "-url=jdbc:postgresql://${var.database_endpoint}:5432/unitsync?sslmode=require",
        "-user=app",
        "migrate",
      ]

      secrets = [
        {
          name      = "FLYWAY_PASSWORD"
          valueFrom = "${var.database_password_secret_arn}:password::"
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

  lifecycle {
    ignore_changes = [container_definitions]
  }
}
