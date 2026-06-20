locals {
  alerts_topic_name         = "${var.name_prefix}-sns-topic-alerts-reg-01"
  backend_log_group_name    = "/${var.project_prefix}/${var.env_slug}/ecs/backend-api"
  alert_scheduler_rule_name = "${var.name_prefix}-eventbridge-alerts-runner-reg-01"
  discord_lambda_name       = "${var.name_prefix}-lambda-discord-alerts-reg-01"
  log_forwarder_lambda_name = "${var.name_prefix}-lambda-log-forwarder-reg-01"
}
