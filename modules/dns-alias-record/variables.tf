variable "hosted_zone_id" {
  description = "Route 53 hosted zone ID that owns the record."
  type        = string
}

variable "record_name" {
  description = "DNS name to publish (for example api.stg.unitsync.one)."
  type        = string
}

variable "alias_dns_name" {
  description = "Alias target DNS name (ALB or CloudFront domain name)."
  type        = string
}

variable "alias_zone_id" {
  description = "Route 53 hosted zone ID for the alias target."
  type        = string
}

variable "evaluate_target_health" {
  description = "Whether Route 53 should evaluate target health for the alias."
  type        = bool
  default     = true
}
