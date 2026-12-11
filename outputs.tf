output "rds_endpoint" {
  description = "Host de conexão do RDS PostgreSQL"
  value       = aws_db_instance.postgres.address
}

output "secret_password_name" {
  description = "Nome do segredo no Secrets Manager contendo apenas a senha"
  value       = aws_secretsmanager_secret.db_password.name
}

output "ssm_parameters_prefix" {
  description = "Prefixo dos parâmetros gratuitos no SSM Parameter Store"
  value       = "/${var.project_name}/database/"
}
