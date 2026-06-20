output "parameter_prefix" {
  description = "SSM parameter prefix for backend runtime configuration."
  value       = module.secrets.parameter_prefix
}
