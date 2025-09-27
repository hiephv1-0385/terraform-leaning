###################
# Launch Template
###################
resource "aws_launch_template" "web" {
  name_prefix   = "${var.project}-${var.env}-web-"
  image_id      = data.aws_ami.amazon_linux.id
  instance_type = var.auto_scaling_group.instance_type
  key_name      = var.auto_scaling_group.key_pair_name

  vpc_security_group_ids = [data.terraform_remote_state.general.outputs.web_server_security_group_id]

  iam_instance_profile {
    name = aws_iam_instance_profile.ec2_profile.name
  }

  block_device_mappings {
    device_name = "/dev/xvda"
    ebs {
      volume_size = var.auto_scaling_group.volume_size
      volume_type = var.auto_scaling_group.volume_type
      encrypted   = var.auto_scaling_group.encrypted
    }
  }

  user_data = base64encode(templatefile("${path.module}/user_data.sh", {
    project               = var.project
    env                   = var.env
    rds_endpoint          = data.terraform_remote_state.general.outputs.rds_endpoint
    rds_db_name           = data.terraform_remote_state.general.outputs.rds_db_name
    redis_endpoint        = data.terraform_remote_state.general.outputs.elasticache_endpoint
    product_images_bucket = data.terraform_remote_state.frontend.outputs.product_images_bucket_name
    static_assets_bucket  = data.terraform_remote_state.frontend.outputs.static_assets_bucket_name
    cdn_domain            = data.terraform_remote_state.frontend.outputs.product_images_cloudfront_domain_name
  }))

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name = "${var.project}-${var.env}-web-server"
      Type = "WebServer"
    }
  }

  tag_specifications {
    resource_type = "volume"
    tags = {
      Name = "${var.project}-${var.env}-web-server-volume"
      Type = "WebServerVolume"
    }
  }

  tags = {
    Name = "${var.project}-${var.env}-web-launch-template"
  }

  lifecycle {
    create_before_destroy = true
  }
}

###################
# Auto Scaling Group
###################
resource "aws_autoscaling_group" "web" {
  name                      = "${var.project}-${var.env}-web-asg"
  vpc_zone_identifier       = data.terraform_remote_state.general.outputs.private_subnet_ids
  target_group_arns         = [aws_lb_target_group.web.arn]
  health_check_type         = var.auto_scaling_group.health_check_type
  health_check_grace_period = var.auto_scaling_group.health_check_grace_period

  min_size         = var.auto_scaling_group.min_size
  max_size         = var.auto_scaling_group.max_size
  desired_capacity = var.auto_scaling_group.desired_capacity

  default_cooldown = var.auto_scaling_group.default_cooldown

  launch_template {
    id      = aws_launch_template.web.id
    version = "$Latest"
  }

  enabled_metrics = [
    "GroupMinSize",
    "GroupMaxSize",
    "GroupDesiredCapacity",
    "GroupInServiceInstances",
    "GroupTotalInstances"
  ]

  tag {
    key                 = "Name"
    value               = "${var.project}-${var.env}-web-asg-instance"
    propagate_at_launch = true
  }

  tag {
    key                 = "Type"
    value               = "WebServer"
    propagate_at_launch = true
  }

  instance_refresh {
    strategy = "Rolling"
    preferences {
      min_healthy_percentage = 50
      instance_warmup        = 300
    }
  }

  lifecycle {
    create_before_destroy = true
    ignore_changes        = [desired_capacity]
  }
}

###################
# Auto Scaling Policies
###################

# Scale Up Policy
resource "aws_autoscaling_policy" "scale_up" {
  name                   = "${var.project}-${var.env}-scale-up"
  scaling_adjustment     = 2
  adjustment_type        = "ChangeInCapacity"
  cooldown               = var.scaling_policies.scale_up_cooldown
  autoscaling_group_name = aws_autoscaling_group.web.name
}

# Scale Down Policy
resource "aws_autoscaling_policy" "scale_down" {
  name                   = "${var.project}-${var.env}-scale-down"
  scaling_adjustment     = -1
  adjustment_type        = "ChangeInCapacity"
  cooldown               = var.scaling_policies.scale_down_cooldown
  autoscaling_group_name = aws_autoscaling_group.web.name
}

# Target Tracking Scaling Policy
resource "aws_autoscaling_policy" "cpu_target_tracking" {
  name                   = "${var.project}-${var.env}-cpu-target-tracking"
  policy_type            = "TargetTrackingScaling"
  autoscaling_group_name = aws_autoscaling_group.web.name

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }
    target_value = var.scaling_policies.target_value
  }
}

###################
# CloudWatch Alarms
###################

# High CPU Alarm
resource "aws_cloudwatch_metric_alarm" "high_cpu" {
  alarm_name          = "${var.project}-${var.env}-high-cpu"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = "120"
  statistic           = "Average"
  threshold           = var.scaling_policies.scale_up_threshold
  alarm_description   = "This metric monitors ec2 cpu utilization"
  alarm_actions       = [aws_autoscaling_policy.scale_up.arn]

  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.web.name
  }

  tags = {
    Name = "${var.project}-${var.env}-high-cpu-alarm"
  }
}

# Low CPU Alarm
resource "aws_cloudwatch_metric_alarm" "low_cpu" {
  alarm_name          = "${var.project}-${var.env}-low-cpu"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = "120"
  statistic           = "Average"
  threshold           = var.scaling_policies.scale_down_threshold
  alarm_description   = "This metric monitors ec2 cpu utilization"
  alarm_actions       = [aws_autoscaling_policy.scale_down.arn]

  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.web.name
  }

  tags = {
    Name = "${var.project}-${var.env}-low-cpu-alarm"
  }
}

###################
# Scheduled Scaling Actions
###################
resource "aws_autoscaling_schedule" "scale_up_for_flash_sale" {
  count = length(var.scheduled_scaling)

  scheduled_action_name  = var.scheduled_scaling[count.index].scheduled_action_name
  min_size               = var.scheduled_scaling[count.index].min_size
  max_size               = var.scheduled_scaling[count.index].max_size
  desired_capacity       = var.scheduled_scaling[count.index].desired_capacity
  recurrence             = var.scheduled_scaling[count.index].recurrence
  start_time             = var.scheduled_scaling[count.index].start_time
  end_time               = var.scheduled_scaling[count.index].end_time
  autoscaling_group_name = aws_autoscaling_group.web.name
}

###################
# Data Sources
###################
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}
