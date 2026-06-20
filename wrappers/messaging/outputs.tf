output "queue_url" {
  description = "WhatsApp outbound queue URL."
  value       = module.sqs.queue_url
}

output "queue_arn" {
  description = "WhatsApp outbound queue ARN."
  value       = module.sqs.queue_arn
}
