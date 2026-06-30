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
