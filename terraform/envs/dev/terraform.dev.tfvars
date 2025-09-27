project = "flashsale"
env     = "dev"
region  = "ap-southeast-1"  # LOCKED to ap-southeast-1

vpc = {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true
}

public_subnets = [
  {
    cidr_block        = "10.0.1.0/24"
    availability_zone = "ap-southeast-1a"
  },
  {
    cidr_block        = "10.0.2.0/24"
    availability_zone = "ap-southeast-1b"
  }
]

private_subnets = [
  {
    cidr_block        = "10.0.11.0/24"
    availability_zone = "ap-southeast-1a"
  },
  {
    cidr_block        = "10.0.12.0/24"
    availability_zone = "ap-southeast-1b"
  }
]

database_subnets = [
  {
    cidr_block        = "10.0.21.0/24"
    availability_zone = "ap-southeast-1a"
  },
  {
    cidr_block        = "10.0.22.0/24"
    availability_zone = "ap-southeast-1b"
  }
]

# FREE TIER RDS - Single AZ, minimal config
rds = {
  engine                = "mysql"
  engine_version        = "8.0.35"
  instance_class        = "db.t3.micro"      # FREE TIER
  allocated_storage     = 20                 # FREE TIER (20GB)
  max_allocated_storage = 20                 # No auto-scaling to prevent charges
  storage_type          = "gp2"              # FREE TIER storage
  storage_encrypted     = false              # Disabled to avoid charges
  multi_az              = false              # FREE TIER - Single AZ only
  publicly_accessible   = false
  backup_retention      = 0                  # Minimal to avoid charges
  backup_window         = "03:00-04:00"
  maintenance_window    = "sun:04:00-sun:05:00"
  deletion_protection   = false
  skip_final_snapshot   = true
  db_name               = "flashsaledb"
  username              = "admin"
  password              = "changeme123!"
}

# DISABLED FOR FREE TIER - ElastiCache costs money
elasticache = {
  node_type                  = "cache.t3.micro"
  num_cache_nodes            = 0              # DISABLED
  engine_version             = "7.0"
  port                       = 6379
  parameter_group_name       = "default.redis7.x"
  subnet_group_name          = ""
  security_group_ids         = []
  maintenance_window         = "sun:05:00-sun:06:00"
  snapshot_retention_limit   = 0
  snapshot_window            = "03:00-05:00"
  at_rest_encryption_enabled = false
  transit_encryption_enabled = false
}

# FREE TIER S3 - Basic configuration
s3_buckets = {
  product_images = {
    versioning_enabled  = false              # Disabled to save space
    encryption_enabled  = false              # Disabled for free tier
    public_read_enabled = true               # For static serving
    cors_enabled        = true
  }
}

# DISABLED FOR FREE TIER - CloudFront costs money for HTTPS
cloudfront = {
  price_class            = "PriceClass_100"
  enabled                = false             # DISABLED
  compress               = true
  default_ttl            = 86400
  max_ttl                = 31536000
  min_ttl                = 0
  viewer_protocol_policy = "allow-all"      # HTTP only for free
}

alb = {
  load_balancer_type  = "application"
  internal            = false
  idle_timeout        = 60
  deletion_protection = false
  access_logs_enabled = false               # Disabled to avoid S3 charges
}

# FREE TIER Auto Scaling - Minimal configuration
auto_scaling_group = {
  min_size                  = 1
  max_size                  = 2              # Limited for free tier
  desired_capacity          = 1              # Start with 1 instance
  health_check_type         = "EC2"          # Simpler health check
  health_check_grace_period = 300
  default_cooldown          = 300
  instance_type             = "t2.micro"     # FREE TIER only
  key_pair_name             = "flashsale-dev-free"
  volume_size               = 8              # FREE TIER (8GB)
  volume_type               = "gp2"          # FREE TIER storage
  encrypted                 = false          # Disabled for free tier
}

scaling_policies = {
  scale_up_threshold   = 80                 # Higher threshold
  scale_down_threshold = 20                 # Lower threshold
  scale_up_cooldown    = 300
  scale_down_cooldown  = 300
  target_value         = 70
}

# MINIMAL scheduled scaling for FREE TIER
scheduled_scaling = [
  {
    scheduled_action_name = "morning-scale-up"
    min_size              = 1
    max_size              = 2
    desired_capacity      = 2
    recurrence            = "0 9 * * MON-FRI"  # 9 AM weekdays
    start_time            = ""
    end_time              = ""
  },
  {
    scheduled_action_name = "evening-scale-down"
    min_size              = 1
    max_size              = 2
    desired_capacity      = 1
    recurrence            = "0 18 * * MON-FRI" # 6 PM weekdays
    start_time            = ""
    end_time              = ""
  }
]

security_groups = {
  alb = {
    description = "ALB Security Group - FREE TIER"
    ingress_rules = [
      {
        from_port   = 80
        to_port     = 80
        protocol    = "tcp"
        cidr_blocks = ["0.0.0.0/0"]
      }
      # HTTPS disabled for free tier
    ]
    egress_rules = [
      {
        from_port   = 0
        to_port     = 0
        protocol    = "-1"
        cidr_blocks = ["0.0.0.0/0"]
      }
    ]
  }
}
