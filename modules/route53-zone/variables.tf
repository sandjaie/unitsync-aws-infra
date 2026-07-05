variable "zone_name" {
  description = "Public Route 53 hosted zone name."
  type        = string
}

variable "comment" {
  description = "Comment for the Route 53 hosted zone."
  type        = string
  default     = "Managed by OpenTofu."
}

variable "tags" {
  description = "Additional tags applied to the hosted zone."
  type        = map(string)
  default     = {}
}
