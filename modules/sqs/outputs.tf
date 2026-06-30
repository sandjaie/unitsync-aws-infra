output "queue_url" {
  description = "WhatsApp outbound queue URL."
  value       = aws_sqs_queue.this.url
}

output "queue_arn" {
  description = "WhatsApp outbound queue ARN."
  value       = aws_sqs_queue.this.arn
}

output "dlq_url" {
  description = "WhatsApp outbound dead-letter queue URL."
  value       = aws_sqs_queue.dlq.url
}

output "dlq_arn" {
  description = "WhatsApp outbound dead-letter queue ARN."
  value       = aws_sqs_queue.dlq.arn
}
