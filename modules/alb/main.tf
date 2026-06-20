locals {
  # ALB names are length constrained, so keep the physical name short and tag the full name.
  physical_name = "${var.project_prefix}-${var.env_slug}-api-alb-01"
  full_name     = "${var.name_prefix}-load-balancer-api-public-reg-01"

  target_group_physical_name = "${var.project_prefix}-${var.env_slug}-api-tg-01"
  target_group_full_name     = "${var.name_prefix}-target-group-backend-api-reg-01"
  listener_protocol          = "HTTPS"
}
