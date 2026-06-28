locals {
  alerts_topic_name         = "${var.name_prefix}-sns-topic-alerts-reg-01"
  backend_log_group_name    = "/${var.project_prefix}/${var.env_slug}/ecs/backend-api"
  alert_scheduler_rule_name = "${var.name_prefix}-eventbridge-alerts-runner-reg-01"
  discord_lambda_name       = "${var.name_prefix}-lambda-discord-alerts-reg-01"
  log_forwarder_lambda_name = "${var.name_prefix}-lambda-log-forwarder-reg-01"

  alb_5xx_alarm_name       = "${var.name_prefix}-cloudwatch-alarm-alb-5xx-reg-01"
  alb_unhealthy_alarm_name = "${var.name_prefix}-cloudwatch-alarm-alb-unhealthy-reg-01"
}

# SNS topic that all alarms publish to. Subscriptions (email / Discord lambda /
# chatbot) are managed out of band so they are not torn down by infra applies; a
# subscription resource would belong here once the endpoint is decided.
#trivy:ignore:AWS-0136 AWS-managed SNS key is used for day-one cost/control simplicity.
resource "aws_sns_topic" "this" {
  name              = local.alerts_topic_name
  kms_master_key_id = "alias/aws/sns"

  tags = merge(var.tags, {
    Name      = local.alerts_topic_name
    FullName  = local.alerts_topic_name
    Stack     = "observability"
    Component = "alerts"
  })
}

# ALB 5xx errors: namespace AWS/ApplicationELB, sum over a 5-minute period.
# Catches the load balancer returning 5xx (backend unavailable / overloaded).
resource "aws_cloudwatch_metric_alarm" "alb_5xx" {
  alarm_name          = local.alb_5xx_alarm_name
  alarm_description   = "ALB is returning HTTP 5xx responses."
  namespace           = "AWS/ApplicationELB"
  metric_name         = "HTTPCode_ELB_5XX_Count"
  statistic           = "Sum"
  period              = 300
  evaluation_periods  = 1
  comparison_operator = "GreaterThanOrEqualToThreshold"
  threshold           = var.alb_5xx_threshold
  treat_missing_data  = "notBreaching"

  dimensions = {
    LoadBalancer = var.alb_arn_suffix
  }

  alarm_actions = [aws_sns_topic.this.arn]
  ok_actions    = [aws_sns_topic.this.arn]

  tags = merge(var.tags, {
    Name      = local.alb_5xx_alarm_name
    FullName  = local.alb_5xx_alarm_name
    Stack     = "observability"
    Component = "alb-5xx"
  })
}

# ALB unhealthy hosts: target group reporting one or more unhealthy targets.
resource "aws_cloudwatch_metric_alarm" "alb_unhealthy_hosts" {
  alarm_name          = local.alb_unhealthy_alarm_name
  alarm_description   = "ALB has one or more unhealthy targets."
  namespace           = "AWS/ApplicationELB"
  metric_name         = "UnHealthyHostCount"
  statistic           = "Maximum"
  period              = 300
  evaluation_periods  = 1
  comparison_operator = "GreaterThanOrEqualToThreshold"
  threshold           = var.alb_unhealthy_host_threshold
  treat_missing_data  = "notBreaching"

  dimensions = {
    LoadBalancer = var.alb_arn_suffix
  }

  alarm_actions = [aws_sns_topic.this.arn]
  ok_actions    = [aws_sns_topic.this.arn]

  tags = merge(var.tags, {
    Name      = local.alb_unhealthy_alarm_name
    FullName  = local.alb_unhealthy_alarm_name
    Stack     = "observability"
    Component = "alb-unhealthy"
  })
}

# DEFERRED: RDS (FreeStorageSpace / CPUUtilization / connection count) and SQS
# DLQ depth (ApproximateNumberOfMessagesVisible) alarms are not created here
# because this module is not yet wired with the RDS instance id or the queue
# name. Adding them would require new required inputs fed from terragrunt
# dependencies (database + queue stacks), which is out of scope for this stub.
# ECS RunningTaskCount is also deferred because it requires Container Insights,
# which is intentionally disabled for day-one cost control.
