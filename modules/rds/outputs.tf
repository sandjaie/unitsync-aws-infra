output "endpoint" {
  description = "Postgres endpoint."
  value       = aws_db_instance.this.address
}

output "port" {
  description = "Postgres port."
  value       = 5432
}

output "db_instance_id" {
  description = "RDS instance identifier."
  value       = aws_db_instance.this.id
}

output "arn" {
  description = "RDS instance ARN."
  value       = aws_db_instance.this.arn
}
