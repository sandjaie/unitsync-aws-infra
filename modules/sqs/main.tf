locals {
  queue_name = "${var.name_prefix}-sqs-whatsapp-outbound-reg-01"
  dlq_name   = "${var.name_prefix}-sqs-dlq-whatsapp-outbound-reg-01"
}
