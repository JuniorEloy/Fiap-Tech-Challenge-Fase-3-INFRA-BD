variable "aws_region" {
  description = "Região AWS"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Prefixo dos recursos do projeto"
  type        = string
  default     = "mecanicar"
}

variable "db_name" {
  description = "Nome do banco de dados inicial"
  type        = string
  default     = "mecanicar"
}

variable "db_username" {
  description = "Usuário master do PostgreSQL"
  type        = string
  default     = "mecanicar_admin"
}
