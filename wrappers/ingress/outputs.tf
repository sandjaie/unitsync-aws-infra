output "alb_dns_name" {
  description = "ALB DNS name."
  value       = module.alb.dns_name
}

output "alb_zone_id" {
  description = "ALB Route 53 zone ID."
  value       = module.alb.zone_id
}

output "alb_arn_suffix" {
  description = "ALB ARN suffix for CloudWatch metrics."
  value       = module.alb.arn_suffix
}

output "target_group_arn" {
  description = "Backend target group ARN."
  value       = module.alb.target_group_arn
}

output "target_group_arn_suffix" {
  description = "Backend target group ARN suffix for CloudWatch metrics."
  value       = module.alb.target_group_arn_suffix
}

output "dns_target" {
  description = "API DNS alias published (or intended) in the shared hosted zone."
  value = {
    record_name = var.api_domain_name
    target      = module.alb.dns_name
    zone_id     = module.alb.zone_id
    routing     = "alias"
    fqdn        = try(module.api_dns_record[0].record_fqdn, null)
  }
}
