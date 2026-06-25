output "alerts_topic_arn" {
  description = "SNS topic ARN for infrastructure alerts."
  value       = aws_sns_topic.this.arn
}

