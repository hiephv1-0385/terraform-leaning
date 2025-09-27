output "aws_account_id" {
  value       = <<VALUE

  Check AWS Env:
    Project : "${var.project}" | Env: "${var.env}"
    AWS Account ID: "${data.aws_caller_identity.current.account_id}"
    AWS Account ARN: "${data.aws_caller_identity.current.arn}"
  VALUE
  description = "Show information about project, environment and account"
}

#Output VPC
output "vpc_id" {
  value       = aws_vpc.main.id
  description = "ID of the VPC"
}

output "vpc_cidr_block" {
  value       = aws_vpc.main.cidr_block
  description = "CIDR block of the VPC"
}

#Output Subnets
output "public_subnet_ids" {
  value       = aws_subnet.public[*].id
  description = "IDs of the public subnets"
}

output "private_subnet_ids" {
  value       = aws_subnet.private[*].id
  description = "IDs of the private subnets"
}

output "database_subnet_ids" {
  value       = aws_subnet.database[*].id
  description = "IDs of the database subnets"
}

#Output Security Groups
output "alb_security_group_id" {
  value       = aws_security_group.alb.id
  description = "ID of the ALB security group"
}

output "web_server_security_group_id" {
  value       = aws_security_group.web_server.id
  description = "ID of the web server security group"
}

output "rds_security_group_id" {
  value       = aws_security_group.rds.id
  description = "ID of the RDS security group"
}

output "elasticache_security_group_id" {
  value       = aws_security_group.elasticache.id
  description = "ID of the ElastiCache security group"
}

#Output RDS
output "rds_endpoint" {
  value       = aws_db_instance.main.endpoint
  description = "RDS instance endpoint"
  sensitive   = true
}

output "rds_port" {
  value       = aws_db_instance.main.port
  description = "RDS instance port"
}

output "rds_db_name" {
  value       = aws_db_instance.main.db_name
  description = "RDS database name"
}

#Output ElastiCache (only if enabled)
output "elasticache_endpoint" {
  value       = var.elasticache.num_cache_nodes > 0 ? aws_elasticache_replication_group.redis[0].primary_endpoint_address : null
  description = "ElastiCache Redis primary endpoint (null if disabled for FREE TIER)"
  sensitive   = true
}

output "elasticache_port" {
  value       = var.elasticache.num_cache_nodes > 0 ? aws_elasticache_replication_group.redis[0].port : 6379
  description = "ElastiCache Redis port (default 6379 if disabled)"
}

#Output Route Tables
output "public_route_table_id" {
  value       = aws_route_table.public.id
  description = "ID of the public route table"
}

output "private_route_table_ids" {
  value       = aws_route_table.private[*].id
  description = "IDs of the private route tables"
}

output "database_route_table_id" {
  value       = aws_route_table.database.id
  description = "ID of the database route table"
}
