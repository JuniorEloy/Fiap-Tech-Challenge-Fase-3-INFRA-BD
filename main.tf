# ------------------------------------------------------------------------------
# 1. Rede (VPC Default e Subnets)
# ------------------------------------------------------------------------------
data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

resource "aws_db_subnet_group" "rds_subnet_group" {
  name       = "${var.project_name}-rds-subnet-group"
  subnet_ids = data.aws_subnets.default.ids

  tags = {
    Name = "${var.project_name}-rds-subnet-group"
  }
}

# ------------------------------------------------------------------------------
# 2. Security Group do RDS (Porta 5432 liberada apenas dentro da VPC)
# ------------------------------------------------------------------------------
resource "aws_security_group" "rds_sg" {
  name        = "${var.project_name}-rds-sg"
  description = "Permite acesso PostgreSQL (5432) apenas de recursos dentro da VPC"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    description = "PostgreSQL from VPC (EKS e Lambda)"
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    cidr_blocks = [data.aws_vpc.default.cidr_block]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# ------------------------------------------------------------------------------
# 3. Geração automática da senha (sem expor em código ou logs)
# ------------------------------------------------------------------------------
resource "random_password" "db_password" {
  length           = 20
  special          = true
  override_special = "!#$%&*()-_=+[]{}<>:?" # Evita '@', '/' e ':' que quebram a DATABASE_URL
}

# ------------------------------------------------------------------------------
# 4. RDS PostgreSQL - Configuração de Menor Custo Possível
# ------------------------------------------------------------------------------
resource "aws_db_instance" "postgres" {
  identifier              = "${var.project_name}-db"
  engine                  = "postgres"
  engine_version          = "16"
  instance_class          = "db.t4g.micro" # Instância Graviton mais barata (~$0.016/h)
  allocated_storage       = 20             # Mínimo padrão sem custo extra de IOPS
  storage_type            = "gp2"
  db_name                 = var.db_name
  username                = var.db_username
  password                = random_password.db_password.result
  port                    = 5432
  multi_az                = false # Sem custo dobrado de standby
  publicly_accessible     = false
  backup_retention_period = 0     # Sem custo de armazenamento de backup
  skip_final_snapshot     = true
  deletion_protection     = false
  vpc_security_group_ids  = [aws_security_group.rds_sg.id]
  db_subnet_group_name    = aws_db_subnet_group.rds_subnet_group.name
}

# ------------------------------------------------------------------------------
# 5. AWS Secrets Manager 
# ------------------------------------------------------------------------------
resource "aws_secretsmanager_secret" "db_password" {
  name                    = "${var.project_name}/database/password"
  description             = "Senha master do RDS PostgreSQL (única secret paga)"
  recovery_window_in_days = 0
}

resource "aws_secretsmanager_secret_version" "db_password_version" {
  secret_id     = aws_secretsmanager_secret.db_password.id
  secret_string = random_password.db_password.result
}

# ------------------------------------------------------------------------------
# 6. AWS SSM Parameter Store 
# ------------------------------------------------------------------------------
resource "aws_ssm_parameter" "db_host" {
  name      = "/${var.project_name}/database/host"
  type      = "String"
  value     = aws_db_instance.postgres.address
  overwrite = true
}

resource "aws_ssm_parameter" "db_port" {
  name      = "/${var.project_name}/database/port"
  type      = "String"
  value     = tostring(aws_db_instance.postgres.port)
  overwrite = true
}

resource "aws_ssm_parameter" "db_name" {
  name      = "/${var.project_name}/database/name"
  type      = "String"
  value     = aws_db_instance.postgres.db_name
  overwrite = true
}

resource "aws_ssm_parameter" "db_user" {
  name      = "/${var.project_name}/database/user"
  type      = "String"
  value     = aws_db_instance.postgres.username
  overwrite = true
}
