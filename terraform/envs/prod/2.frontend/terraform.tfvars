# Basic Configuration
project = "flashsale"
env     = "prod"
region  = "ap-southeast-1"

# VPC Configuration
vpc = {
  cidr_block           = "10.2.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true
}

# Public Subnets Configuration
public_subnets = [
  {
    cidr_block        = "10.2.1.0/24"
    availability_zone = "ap-southeast-1a"
  },
  {
    cidr_block        = "10.2.2.0/24"
    availability_zone = "ap-southeast-1b"
  }
]

# Private Subnets Configuration  
private_subnets = [
  {
    cidr_block        = "10.2.11.0/24"
    availability_zone = "ap-southeast-1a"
  },
  {
    cidr_block        = "10.2.12.0/24"
    availability_zone = "ap-southeast-1b"
  }
]

# Database Subnets Configuration
database_subnets = [
  {
    cidr_block        = "10.2.21.0/24"
    availability_zone = "ap-southeast-1a"
  },
  {
    cidr_block        = "10.2.22.0/24"
    availability_zone = "ap-southeast-1b"
  }
]

# RDS Configuration - FREE TIER
rds = {
  engine                = "mysql"
  engine_version        = "8.0.35"
  instance_class        = "db.t3.micro"      # ✅ FREE TIER (was db.r5.large)
  allocated_storage     = 20                 # ✅ FREE TIER (was 200GB)
  max_allocated_storage = 20                 # ✅ No auto scaling
  storage_type          = "gp2"              # ✅ FREE TIER (was gp3)
  storage_encrypted     = false              # ✅ FREE (encryption may charge)
  multi_az              = false              # ✅ FREE (was true = expensive)
  publicly_accessible   = false
  backup_retention      = 7                  # ✅ FREE TIER max (was 30)
  backup_window         = "03:00-04:00"
  maintenance_window    = "Sun:04:00-Sun:05:00"
  deletion_protection   = false             # ✅ Easy cleanup (was true)
  skip_final_snapshot   = true              # ✅ FREE (was false)
  db_name               = "flashsale"
  username              = "admin"
  password              = "FreeTierPassword123!"
}

# ElastiCache Configuration - FREE TIER MINIMAL  
elasticache = {
  node_type                  = "cache.t3.micro"     # ✅ Smallest possible (was cache.r6g.large)
  num_cache_nodes            = 1
  engine_version             = "7.0"
  port                       = 6379
  parameter_group_name       = "default.redis7"
  subnet_group_name          = "flashsale-prod-cache-subnet-group"
  security_group_ids         = []
  maintenance_window         = "sun:05:00-sun:06:00"
  snapshot_retention_limit   = 0                    # ✅ No snapshots to save cost (was 7)
  snapshot_window            = ""               # ✅ No snapshot window needed
  at_rest_encryption_enabled = false          # ✅ FREE (encryption may charge)
  transit_encryption_enabled = false
}

# S3 Configuration - FREE TIER OPTIMIZED
s3_buckets = {
  assets = {
    versioning_enabled  = false             # ✅ Save storage space (was true)
    encryption_enabled  = false             # ✅ FREE (encryption may charge)
    public_read_enabled = true              # ✅ For static assets
    cors_enabled        = true
  }
  # Remove backups bucket to save on free tier storage
}

# CloudFront Configuration - FREE TIER OPTIMIZED
cloudfront = {
  price_class            = "PriceClass_100"  # ✅ Cheapest option
  enabled                = true
  compress               = true
  default_ttl            = 86400
  max_ttl                = 31536000
  min_ttl                = 0
  viewer_protocol_policy = "allow-all"      # ✅ Don't force HTTPS (simpler)
}

# ALB Configuration - FREE TIER
alb = {
  load_balancer_type  = "application"
  internal            = false
  idle_timeout        = 60
  deletion_protection = false
  access_logs_enabled = false             # ✅ Disable to save S3 costs (was true)
}

# Auto Scaling Group Configuration - FREE TIER
auto_scaling_group = {
  min_size                  = 1              # ✅ Only 1 instance (was 2)
  max_size                  = 2              # ✅ Max 2 for testing (was 10)
  desired_capacity          = 1              # ✅ Only 1 running (was 4)
  health_check_type         = "EC2"          # ✅ Simpler than ELB
  health_check_grace_period = 300
  default_cooldown          = 300
  instance_type             = "t2.micro"     # ✅ FREE TIER (was t3.medium)
  key_pair_name             = "flashsale-prod-key"  # ✅ Fixed env name
  volume_size               = 8              # ✅ FREE TIER limit (was 20)
  volume_type               = "gp2"          # ✅ FREE TIER (was gp3)
  encrypted                 = false          # ✅ FREE (encryption may charge)
}

# Scaling Policies Configuration
scaling_policies = {
  scale_up_threshold   = 70.0
  scale_down_threshold = 30.0
  scale_up_cooldown    = 300
  scale_down_cooldown  = 300
  target_value         = 50.0
}

# Scheduled Scaling Configuration - DISABLED FOR FREE TIER
scheduled_scaling = []  # ✅ No scheduled scaling to avoid unexpected costs

# Security Groups Configuration
security_groups = {
  web = {
    description = "Security group for web servers"
    ingress_rules = [
      {
        from_port   = 80
        to_port     = 80
        protocol    = "tcp"
        cidr_blocks = ["0.0.0.0/0"]
      },
      {
        from_port   = 443
        to_port     = 443
        protocol    = "tcp"
        cidr_blocks = ["0.0.0.0/0"]
      }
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
  
  db = {
    description = "Security group for database"
    ingress_rules = [
      {
        from_port   = 3306
        to_port     = 3306
        protocol    = "tcp"
        cidr_blocks = ["10.2.0.0/16"]
      }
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
  
  cache = {
    description = "Security group for Redis cache"
    ingress_rules = [
      {
        from_port   = 6379
        to_port     = 6379
        protocol    = "tcp"
        cidr_blocks = ["10.2.0.0/16"]
      }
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