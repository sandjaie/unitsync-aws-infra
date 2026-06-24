locals {
  cluster_name = "${var.name_prefix}-ecs-cluster-main-reg-01"
  service_name = "${var.name_prefix}-ecs-service-backend-api-reg-01"
  task_family  = "${var.name_prefix}-ecs-task-backend-api-reg-01"
  network_mode = var.assign_public_ip ? "public-subnet-public-ip" : "private-subnet"

  runtime_secret_name     = var.runtime_secret_name
  config_parameter_prefix = var.config_parameter_prefix
}
