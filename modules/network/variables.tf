variable "env" {
  description = "Long environment name."
  type        = string
}

variable "env_slug" {
  description = "Short environment slug used in AWS names."
  type        = string
}

variable "aws_region" {
  description = "AWS region for this environment."
  type        = string
}

variable "project_prefix" {
  description = "Short project prefix used in AWS names."
  type        = string
}

variable "project_name" {
  description = "Human-readable project name used in tags."
  type        = string
}

variable "name_prefix" {
  description = "Common readable name prefix: us-<env>-<region>."
  type        = string
}

variable "tags" {
  description = "Additional tags applied to resources."
  type        = map(string)
  default     = {}
}

variable "cidr_block" {
  description = "VPC CIDR block."
  type        = string
}

variable "az_count" {
  description = "Number of availability zones to prepare."
  type        = number
}

variable "fargate_subnet_tier" {
  description = "Subnet tier used by ECS Fargate tasks: public for staging, private for production."
  type        = string

  validation {
    condition     = contains(["public", "private"], var.fargate_subnet_tier)
    error_message = "fargate_subnet_tier must be either public or private."
  }
}

variable "enable_nat_gateway" {
  description = "Whether the network stack should create NAT Gateway egress."
  type        = bool
}

variable "enable_vpc_endpoints" {
  description = "Whether the network stack should create interface/gateway endpoints for private egress."
  type        = bool
}

variable "vpc_endpoint_services" {
  description = "AWS service short names for VPC endpoints, for example ecr.api, ecr.dkr, logs, ssm, sqs, and s3."
  type        = list(string)
  default     = []
}
