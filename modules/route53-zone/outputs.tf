output "zone_id" {
  description = "Route 53 hosted zone ID."
  value       = aws_route53_zone.this.zone_id
}

output "name" {
  description = "Route 53 hosted zone name."
  value       = aws_route53_zone.this.name
}

output "name_servers" {
  description = "Route 53 hosted zone name servers."
  value       = aws_route53_zone.this.name_servers
}

output "arn" {
  description = "Route 53 hosted zone ARN."
  value       = aws_route53_zone.this.arn
}
