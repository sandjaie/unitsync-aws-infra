locals {
  queue_name = "${var.name_prefix}-sqs-whatsapp-outbound-reg-01"
  dlq_name   = "${var.name_prefix}-sqs-dlq-whatsapp-outbound-reg-01"
}

# Dead-letter queue for WhatsApp outbound messages. Provisioned now so the
# redrive target exists; remains inert until producers/consumers are wired.
resource "aws_sqs_queue" "dlq" {
  name = local.dlq_name

  # SSE with an SQS-owned key: encryption at rest with no KMS grant management.
  sqs_managed_sse_enabled = true

  # Retain failed messages the full 14 days for investigation.
  message_retention_seconds = 1209600

  tags = merge(var.tags, {
    Name      = local.dlq_name
    FullName  = local.dlq_name
    Stack     = "messaging"
    Component = "whatsapp-outbound"
  })
}

# Main WhatsApp outbound queue. Inert until the backend begins producing.
resource "aws_sqs_queue" "this" {
  name = local.queue_name

  sqs_managed_sse_enabled = true

  # 14 days, the SQS maximum.
  message_retention_seconds = 1209600

  # Send messages to the DLQ after 5 failed receives.
  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.dlq.arn
    maxReceiveCount     = 5
  })

  tags = merge(var.tags, {
    Name      = local.queue_name
    FullName  = local.queue_name
    Stack     = "messaging"
    Component = "whatsapp-outbound"
  })
}
