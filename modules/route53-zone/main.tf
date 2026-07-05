resource "aws_route53_zone" "this" {
  name    = var.zone_name
  comment = var.comment

  lifecycle {
    prevent_destroy = true
  }

  tags = merge(var.tags, {
    Name      = var.zone_name
    FullName  = var.zone_name
    Stack     = "dns"
    Component = "route53-zone"
  })
}
