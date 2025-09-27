#basic
variable "project" {
  description = "Name of project"
  type        = string
}
variable "env" {
  description = "Name of project environment"
  type        = string
}
variable "region" {
  description = "Region of environment"
  type        = string
}

#vpc
variable "vpc" {
  description = "VPC configuration for flash sale e-commerce"
  type = object({
    cidr_block           = string
    enable_dns_hostnames = bool
    enable_dns_support   = bool
  })
}

#subnets
variable "public_subnets" {
  description = "Public subnets configuration"
  type = list(object({
    cidr_block        = string
    availability_zone = string
  }))
}

variable "private_subnets" {
  description = "Private subnets configuration"
  type = list(object({
    cidr_block        = string
    availability_zone = string
  }))
}

variable "database_subnets" {
  description = "Database subnets configuration"
  type = list(object({
    cidr_block        = string
    availability_zone = string
  }))
}

#rds
variable "rds" {
  description = "RDS configuration for flash sale database"
  type = object({
    engine                = string
    engine_version        = string
    instance_class        = string
    allocated_storage     = number
    max_allocated_storage = number
    storage_type          = string
    storage_encrypted     = bool
    multi_az              = bool
    publicly_accessible   = bool
    backup_retention      = number
    backup_window         = string
    maintenance_window    = string
    deletion_protection   = bool
    skip_final_snapshot   = bool
    db_name               = string
    username              = string
    password              = string
  })
}

#elasticache
variable "elasticache" {
  description = "ElastiCache Redis configuration"
  type = object({
    node_type                  = string
    num_cache_nodes            = number
    engine_version             = string
    port                       = number
    parameter_group_name       = string
    subnet_group_name          = string
    security_group_ids         = list(string)
    maintenance_window         = string
    snapshot_retention_limit   = number
    snapshot_window            = string
    at_rest_encryption_enabled = bool
    transit_encryption_enabled = bool
  })
}

#s3
variable "s3_buckets" {
  description = "S3 buckets configuration"
  type = map(object({
    versioning_enabled  = bool
    encryption_enabled  = bool
    public_read_enabled = bool
    cors_enabled        = bool
  }))
}

#cloudfront
variable "cloudfront" {
  description = "CloudFront distribution configuration"
  type = object({
    price_class            = string
    enabled                = bool
    compress               = bool
    default_ttl            = number
    max_ttl                = number
    min_ttl                = number
    viewer_protocol_policy = string
  })
}

#alb
variable "alb" {
  description = "Application Load Balancer configuration"
  type = object({
    load_balancer_type  = string
    internal            = bool
    idle_timeout        = number
    deletion_protection = bool
    access_logs_enabled = bool
  })
}

#asg
variable "auto_scaling_group" {
  description = "Auto Scaling Group configuration"
  type = object({
    min_size                  = number
    max_size                  = number
    desired_capacity          = number
    health_check_type         = string
    health_check_grace_period = number
    default_cooldown          = number
    instance_type             = string
    key_pair_name             = string
    volume_size               = number
    volume_type               = string
    encrypted                 = bool
  })
}

#scaling_policies
variable "scaling_policies" {
  description = "Auto Scaling policies configuration"
  type = object({
    scale_up_threshold   = number
    scale_down_threshold = number
    scale_up_cooldown    = number
    scale_down_cooldown  = number
    target_value         = number
  })
}

#scheduled_scaling
variable "scheduled_scaling" {
  description = "Scheduled scaling for flash sale events"
  type = list(object({
    scheduled_action_name = string
    min_size              = number
    max_size              = number
    desired_capacity      = number
    recurrence            = string
    start_time            = string
    end_time              = string
  }))
}

#security_groups
variable "security_groups" {
  description = "Security groups configuration"
  type = map(object({
    description = string
    ingress_rules = list(object({
      from_port   = number
      to_port     = number
      protocol    = string
      cidr_blocks = list(string)
    }))
    egress_rules = list(object({
      from_port   = number
      to_port     = number
      protocol    = string
      cidr_blocks = list(string)
    }))
  }))
}

