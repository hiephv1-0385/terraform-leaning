project = "flashsale"
env     = "prod"
region  = "ap-northeast-1"

vpc = {
  cidr_block           = "10.2.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true
}

public_subnets = [
  {
    cidr_block        = "10.2.1.0/24"
    availability_zone = "ap-northeast-1a"
  },
  {
    cidr_block        = "10.2.2.0/24"
    availability_zone = "ap-northeast-1c"
  },
  {
    cidr_block        = "10.2.3.0/24"
    availability_zone = "ap-northeast-1d"
  }
]

private_subnets = [
  {
    cidr_block        = "10.2.11.0/24"
    availability_zone = "ap-northeast-1a"
  },
  {
    cidr_block        = "10.2.12.0/24"
    availability_zone = "ap-northeast-1c"
  },
  {
    cidr_block        = "10.2.13.0/24"
    availability_zone = "ap-northeast-1d"
  }
]

database_subnets = [
  {
    cidr_block        = "10.2.21.0/24"
    availability_zone = "ap-northeast-1a"
  },
  {
    cidr_block        = "10.2.22.0/24"
    availability_zone = "ap-northeast-1c"
  },
  {
    cidr_block        = "10.2.23.0/24"
    availability_zone = "ap-northeast-1d"
  }
]

rds = {
  engine                = "mysql"
  engine_version        = "8.0.35"
  instance_class        = "db.r5.large"
  allocated_storage     = 100
  max_allocated_storage = 1000
  storage_type          = "gp2"
  storage_encrypted     = true
  multi_az              = true # Multi-AZ for production
  publicly_accessible   = false
  backup_retention      = 30
  backup_window         = "03:00-04:00"
  maintenance_window    = "sun:04:00-sun:05:00"
  deletion_protection   = true
  skip_final_snapshot   = false
  db_name               = "flashsaledb"
  username              = "admin"
  password              = "SuperSecurePassword123!"
}

elasticache = {
  node_type                  = "cache.r5.large"
  num_cache_nodes            = 3
  engine_version             = "7.0"
  port                       = 6379
  parameter_group_name       = "default.redis7.x"
  subnet_group_name          = ""
  security_group_ids         = []
  maintenance_window         = "sun:05:00-sun:06:00"
  snapshot_retention_limit   = 10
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
  min_size                  = 4
  max_size                  = 50
  desired_capacity          = 8
  health_check_type         = "ELB"
  health_check_grace_period = 300
  default_cooldown          = 300
  instance_type             = "c5.large"
  key_pair_name             = "flashsale-prod-keypair"
  volume_size               = 50
  volume_type               = "gp3"
  encrypted                 = true
}

scaling_policies = {
  scale_up_threshold   = 50
  scale_down_threshold = 15
  scale_up_cooldown    = 300
  scale_down_cooldown  = 600
  target_value         = 30
}

scheduled_scaling = [
  {
    scheduled_action_name = "pre-flash-sale-scale-up-morning"
    min_size              = 15
    max_size              = 50
    desired_capacity      = 20
    recurrence            = "55 7 * * *" # Scale up 5 minutes before 8 AM flash sale
    start_time            = ""
    end_time              = ""
  },
  {
    scheduled_action_name = "flash-sale-peak-morning"
    min_size              = 20
    max_size              = 50
    desired_capacity      = 30
    recurrence            = "0 8 * * *" # Peak capacity at 8 AM
    start_time            = ""
    end_time              = ""
  },
  {
    scheduled_action_name = "pre-flash-sale-scale-up-evening"
    min_size              = 15
    max_size              = 50
    desired_capacity      = 20
    recurrence            = "55 17 * * *" # Scale up 5 minutes before 6 PM flash sale
    start_time            = ""
    end_time              = ""
  },
  {
    scheduled_action_name = "flash-sale-peak-evening"
    min_size              = 20
    max_size              = 50
    desired_capacity      = 30
    recurrence            = "0 18 * * *" # Peak capacity at 6 PM
    start_time            = ""
    end_time              = ""
  },
  {
    scheduled_action_name = "scale-down-after-evening-peak"
    min_size              = 4
    max_size              = 50
    desired_capacity      = 8
    recurrence            = "0 22 * * *" # Scale down at 10 PM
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