###################
# RDS Subnet Group
###################
resource "aws_db_subnet_group" "main" {
  name       = "${var.project}-${var.env}-db-subnet-group"
  subnet_ids = aws_subnet.database[*].id

  tags = {
    Name = "${var.project}-${var.env}-db-subnet-group"
  }
}

###################
# RDS Parameter Group
###################
resource "aws_db_parameter_group" "main" {
  family = "mysql8.0"
  name   = "${var.project}-${var.env}-db-params"

  parameter {
    name  = "innodb_buffer_pool_size"
    value = "{DBInstanceClassMemory*3/4}"
  }

  parameter {
    name  = "slow_query_log"
    value = "1"
  }

  parameter {
    name  = "long_query_time"
    value = "2"
  }

  tags = {
    Name = "${var.project}-${var.env}-db-params"
  }
}

###################
# RDS Instance
###################
resource "aws_db_instance" "main" {
  identifier = "${var.project}-${var.env}-database"

  engine                = var.rds.engine
  engine_version        = var.rds.engine_version
  instance_class        = var.rds.instance_class
  allocated_storage     = var.rds.allocated_storage
  max_allocated_storage = var.rds.max_allocated_storage
  storage_type          = var.rds.storage_type
  storage_encrypted     = var.rds.storage_encrypted

  db_name  = var.rds.db_name
  username = var.rds.username
  password = var.rds.password

  vpc_security_group_ids = [aws_security_group.rds.id]
  db_subnet_group_name   = aws_db_subnet_group.main.name
  parameter_group_name   = aws_db_parameter_group.main.name

  multi_az                = var.rds.multi_az
  publicly_accessible     = var.rds.publicly_accessible
  backup_retention_period = var.rds.backup_retention
  backup_window           = var.rds.backup_window
  maintenance_window      = var.rds.maintenance_window

  deletion_protection = var.rds.deletion_protection
  skip_final_snapshot = var.rds.skip_final_snapshot

  tags = {
    Name = "${var.project}-${var.env}-database"
  }
}
