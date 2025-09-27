###################
# Application Load Balancer
###################
resource "aws_lb" "main" {
  name               = "${var.project}-${var.env}-alb"
  internal           = var.alb.internal
  load_balancer_type = var.alb.load_balancer_type
  security_groups    = [data.terraform_remote_state.general.outputs.alb_security_group_id]
  subnets            = data.terraform_remote_state.general.outputs.public_subnet_ids

  enable_deletion_protection = var.alb.deletion_protection

  access_logs {
    bucket  = data.terraform_remote_state.frontend.outputs.alb_logs_bucket_name
    prefix  = "alb-logs"
    enabled = var.alb.access_logs_enabled
  }

  tags = {
    Name = "${var.project}-${var.env}-alb"
  }
}

###################
# ALB Target Group
###################
resource "aws_lb_target_group" "web" {
  name     = "${var.project}-${var.env}-web-tg"
  port     = 80
  protocol = "HTTP"
  vpc_id   = data.terraform_remote_state.general.outputs.vpc_id

  health_check {
    enabled             = true
    healthy_threshold   = 2
    interval            = 30
    matcher             = "200"
    path                = "/health"
    port                = "traffic-port"
    protocol            = "HTTP"
    timeout             = 5
    unhealthy_threshold = 2
  }

  tags = {
    Name = "${var.project}-${var.env}-web-tg"
  }
}

###################
# ALB Listener
###################
resource "aws_lb_listener" "web" {
  load_balancer_arn = aws_lb.main.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.web.arn
  }
}

# HTTPS Listener (uncomment and configure SSL certificate when needed)
# resource "aws_lb_listener" "web_https" {
#   load_balancer_arn = aws_lb.main.arn
#   port              = "443"
#   protocol          = "HTTPS"
#   ssl_policy        = "ELBSecurityPolicy-TLS-1-2-2017-01"
#   certificate_arn   = var.ssl_certificate_arn

#   default_action {
#     type             = "forward"
#     target_group_arn = aws_lb_target_group.web.arn
#   }

#   tags = {
#     Name = "${var.project}-${var.env}-web-https-listener"
#   }
# }