output "alerts_topic_arn" {
  description = "SNS topic ARN for infrastructure alerts."
  value       = module.observability.alerts_topic_arn
}

