project = "flashsale"
env     = "stg"
region  = "ap-northeast-1"

vpc = {
  cidr_block           = "10.1.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true
}

public_subnets = [
  {
    cidr_block        = "10.1.1.0/24"
    availability_zone = "ap-northeast-1a"
  },
  {
    cidr_block        = "10.1.2.0/24"
    availability_zone = "ap-northeast-1c"
  }
]

private_subnets = [
  {
    cidr_block        = "10.1.11.0/24"
    availability_zone = "ap-northeast-1a"
  },
  {
    cidr_block        = "10.1.12.0/24"
    availability_zone = "ap-northeast-1c"
  }
]

database_subnets = [
  {
    cidr_block        = "10.1.21.0/24"
    availability_zone = "ap-northeast-1a"
  },
  {
    cidr_block        = "10.1.22.0/24"
    availability_zone = "ap-northeast-1c"
  }
]

rds = {
  engine                = "mysql"
  engine_version        = "8.0.35"
  instance_class        = "db.t3.small"
  allocated_storage     = 50
  max_allocated_storage = 200
  storage_type          = "gp2"
  storage_encrypted     = true
  multi_az              = true # Multi-AZ for staging environment
  publicly_accessible   = false
  backup_retention      = 14
  backup_window         = "03:00-04:00"
  maintenance_window    = "sun:04:00-sun:05:00"
  deletion_protection   = true
  skip_final_snapshot   = false
  db_name               = "flashsaledb"
  username              = "admin"
  password              = "changeme123!"
}

elasticache = {
  node_type                  = "cache.t3.small"
  num_cache_nodes            = 2
  engine_version             = "7.0"
  port                       = 6379
  parameter_group_name       = "default.redis7.x"
  subnet_group_name          = ""
  security_group_ids         = []
  maintenance_window         = "sun:05:00-sun:06:00"
  snapshot_retention_limit   = 5
  snapshot_window            = "03:00-05:00"
  at_rest_encryption_enabled = true
  transit_encryption_enabled = true
}

s3_buckets = {
  product_images = {
    versioning_enabled  = true
    encryption_enabled  = true
    public_read_enabled = false
    cors_enabled        = true
  }
  static_assets = {
    versioning_enabled  = true
    encryption_enabled  = true
    public_read_enabled = false
    cors_enabled        = true
  }
}

cloudfront = {
  price_class            = "PriceClass_All"
  enabled                = true
  compress               = true
  default_ttl            = 86400
  max_ttl                = 31536000
  min_ttl                = 0
  viewer_protocol_policy = "redirect-to-https"
}

alb = {
  load_balancer_type  = "application"
  internal            = false
  idle_timeout        = 60
  deletion_protection = true
  access_logs_enabled = true
}

auto_scaling_group = {
  min_size                  = 2
  max_size                  = 15
  desired_capacity          = 4
  health_check_type         = "ELB"
  health_check_grace_period = 300
  default_cooldown          = 300
  instance_type             = "t3.medium"
  key_pair_name             = "flashsale-stg-keypair"
  volume_size               = 30
  volume_type               = "gp3"
  encrypted                 = true
}

scaling_policies = {
  scale_up_threshold   = 60
  scale_down_threshold = 20
  scale_up_cooldown    = 300
  scale_down_cooldown  = 300
  target_value         = 40
}

scheduled_scaling = [
  {
    scheduled_action_name = "scale-up-for-morning-flash-sale"
    min_size              = 6
    max_size              = 20
    desired_capacity      = 10
    recurrence            = "0 8 * * *" # Scale up at 8 AM daily
    start_time            = ""
    end_time              = ""
  },
  {
    scheduled_action_name = "scale-up-for-evening-flash-sale"
    min_size              = 6
    max_size              = 20
    desired_capacity      = 10
    recurrence            = "0 18 * * *" # Scale up at 6 PM daily
    start_time            = ""
    end_time              = ""
  },
  {
    scheduled_action_name = "scale-down-after-peak"
    min_size              = 2
    max_size              = 15
    desired_capacity      = 4
    recurrence            = "0 22 * * *" # Scale down at 10 PM daily
    start_time            = ""
    end_time              = ""
  }
]

security_groups = {
  alb = {
    description = "Security group for Application Load Balancer"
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
}