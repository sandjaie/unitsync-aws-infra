locals {
  # ALB and target-group physical names are length constrained (32 chars), so we
  # keep them short per naming-conventions "AWS Name Length Exceptions" and carry
  # the full readable name in the FullName tag.
  physical_name = "us-${var.env_slug}-api-alb-01"
  full_name     = "${var.name_prefix}-load-balancer-api-public-reg-01"

  target_group_physical_name = "us-${var.env_slug}-api-tg-01"
  target_group_full_name     = "${var.name_prefix}-target-group-backend-api-reg-01"
}

# Internet-facing Application Load Balancer fronting the backend API. Lives in the
# public subnets; the only resource allowed 0.0.0.0/0 ingress (80/443).
#trivy:ignore:AWS-0053 Public API ingress is intentional for the internet-facing backend ALB.
resource "aws_lb" "this" {
  name               = local.physical_name
  load_balancer_type = "application"
  internal           = false

  subnets                    = var.public_subnet_ids
  security_groups            = [var.security_group_id]
  drop_invalid_header_fields = true

  tags = merge(var.tags, {
    Name      = local.physical_name
    FullName  = local.full_name
    Stack     = "ingress"
    Component = "api"
  })
}

# IP target group for the Fargate (awsvpc) backend tasks listening on port 3000.
resource "aws_lb_target_group" "this" {
  name        = local.target_group_physical_name
  target_type = "ip"
  port        = 3000
  protocol    = "HTTP"
  vpc_id      = var.vpc_id

  deregistration_delay = 30

  health_check {
    path                = "/healthz"
    protocol            = "HTTP"
    matcher             = "200"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 3
    unhealthy_threshold = 3
  }

  tags = merge(var.tags, {
    Name      = local.target_group_physical_name
    FullName  = local.target_group_full_name
    Stack     = "ingress"
    Component = "api"
  })
}

# HTTPS listener terminates TLS with the ACM certificate and forwards to the API
# target group. Uses a modern TLS 1.3 capable policy.
resource "aws_lb_listener" "https" {
  load_balancer_arn = aws_lb.this.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-2021-06"
  certificate_arn   = var.certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.this.arn
  }

  tags = merge(var.tags, {
    Name      = "${local.physical_name}-https"
    FullName  = "${local.full_name}-https"
    Stack     = "ingress"
    Component = "api"
  })
}

# HTTP listener exists only to redirect all plaintext traffic to HTTPS.
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.this.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type = "redirect"

    redirect {
      port        = "443"
      protocol    = "HTTPS"
      status_code = "HTTP_301"
    }
  }

  tags = merge(var.tags, {
    Name      = "${local.physical_name}-http"
    FullName  = "${local.full_name}-http"
    Stack     = "ingress"
    Component = "api"
  })
}
