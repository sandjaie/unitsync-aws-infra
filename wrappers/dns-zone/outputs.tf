output "zone_id" {
  description = "Route 53 hosted zone ID."
  value       = module.route53_zone.zone_id
}

output "name" {
  description = "Route 53 hosted zone name."
  value       = module.route53_zone.name
}

output "name_servers" {
  description = "Route 53 hosted zone name servers."
  value       = module.route53_zone.name_servers
}

output "arn" {
  description = "Route 53 hosted zone ARN."
  value       = module.route53_zone.arn
}
