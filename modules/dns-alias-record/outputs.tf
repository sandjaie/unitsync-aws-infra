output "record_name" {
  description = "Published DNS record name."
  value       = aws_route53_record.this.name
}

output "record_fqdn" {
  description = "Fully qualified DNS name for the alias record."
  value       = aws_route53_record.this.fqdn
}
