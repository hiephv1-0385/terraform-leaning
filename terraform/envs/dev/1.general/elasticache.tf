###################
# ElastiCache Resources - FREE TIER DISABLED
###################

# ElastiCache Subnet Group - Only create if ElastiCache is enabled
resource "aws_elasticache_subnet_group" "main" {
  count      = var.elasticache.num_cache_nodes > 0 ? 1 : 0
  name       = "${var.project}-${var.env}-cache-subnet-group"
  subnet_ids = aws_subnet.private[*].id

  tags = {
    Name = "${var.project}-${var.env}-cache-subnet-group"
  }
}

# ElastiCache Parameter Group - Only create if ElastiCache is enabled
resource "aws_elasticache_parameter_group" "redis" {
  count  = var.elasticache.num_cache_nodes > 0 ? 1 : 0
  family = "redis7.x"
  name   = "${var.project}-${var.env}-redis-params"

  parameter {
    name  = "maxmemory-policy"
    value = "allkeys-lru"
  }

  parameter {
    name  = "timeout"
    value = "300"
  }

  tags = {
    Name = "${var.project}-${var.env}-redis-params"
  }
}

# ElastiCache Replication Group - Only create if ElastiCache is enabled
resource "aws_elasticache_replication_group" "redis" {
  count                = var.elasticache.num_cache_nodes > 0 ? 1 : 0
  replication_group_id = "${var.project}-${var.env}-redis"
  description          = "Redis cluster for flash sale e-commerce - DISABLED FOR FREE TIER"

  node_type            = var.elasticache.node_type
  port                 = var.elasticache.port
  parameter_group_name = aws_elasticache_parameter_group.redis[0].name

  num_cache_clusters = var.elasticache.num_cache_nodes

  subnet_group_name  = aws_elasticache_subnet_group.main[0].name
  security_group_ids = [aws_security_group.elasticache.id]

  maintenance_window       = var.elasticache.maintenance_window
  snapshot_retention_limit = var.elasticache.snapshot_retention_limit
  snapshot_window          = var.elasticache.snapshot_window

  at_rest_encryption_enabled = var.elasticache.at_rest_encryption_enabled
  transit_encryption_enabled = var.elasticache.transit_encryption_enabled

  engine_version = var.elasticache.engine_version

  tags = {
    Name = "${var.project}-${var.env}-redis"
  }
}

###################
# CloudWatch Log Group for ElastiCache - Only create if ElastiCache is enabled
###################
resource "aws_cloudwatch_log_group" "elasticache_slow" {
  count             = var.elasticache.num_cache_nodes > 0 ? 1 : 0
  name              = "/aws/elasticache/${var.project}-${var.env}-redis/slow-log"
  retention_in_days = 1  # Minimal retention for free tier

  tags = {
    Name = "${var.project}-${var.env}-elasticache-slow-log"
  }
}
