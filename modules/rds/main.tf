locals {
  instance_name        = "${var.name_prefix}-rds-postgres-core-reg-01"
  subnet_group_name    = "${var.name_prefix}-rds-subnet-group-postgres-core-reg-01"
  parameter_group_name = "${var.name_prefix}-rds-parameter-group-postgres-core-reg-01"
}
