output "aws_account_id" {
  value       = <<VALUE

  Check AWS Env:
    Project : "${var.project}" | Env: "${var.env}"
    AWS Account ID: "${data.aws_caller_identity.current.account_id}"
    AWS Account ARN: "${data.aws_caller_identity.current.arn}"
  VALUE
  description = "Show information about project, environment and account"
}

#Output ALB
output "alb_dns_name" {
  value       = aws_lb.main.dns_name
  description = "DNS name of the Application Load Balancer"
}

output "alb_zone_id" {
  value       = aws_lb.main.zone_id
  description = "Zone ID of the Application Load Balancer"
}

output "alb_arn" {
  value       = aws_lb.main.arn
  description = "ARN of the Application Load Balancer"
}

output "alb_url" {
  value       = "http://${aws_lb.main.dns_name}"
  description = "Full URL of the Application Load Balancer"
}

#Output Target Group
output "target_group_arn" {
  value       = aws_lb_target_group.web.arn
  description = "ARN of the target group"
}

output "target_group_name" {
  value       = aws_lb_target_group.web.name
  description = "Name of the target group"
}

#Output Auto Scaling Group
output "autoscaling_group_name" {
  value       = aws_autoscaling_group.web.name
  description = "Name of the Auto Scaling Group"
}

output "autoscaling_group_arn" {
  value       = aws_autoscaling_group.web.arn
  description = "ARN of the Auto Scaling Group"
}

output "launch_template_id" {
  value       = aws_launch_template.web.id
  description = "ID of the launch template"
}

output "launch_template_latest_version" {
  value       = aws_launch_template.web.latest_version
  description = "Latest version of the launch template"
}

#Output IAM Role
output "ec2_iam_role_name" {
  value       = aws_iam_role.ec2_role.name
  description = "Name of the EC2 IAM role"
}

output "ec2_iam_role_arn" {
  value       = aws_iam_role.ec2_role.arn
  description = "ARN of the EC2 IAM role"
}

output "ec2_instance_profile_name" {
  value       = aws_iam_instance_profile.ec2_profile.name
  description = "Name of the EC2 instance profile"
}

#Output Scaling Policies
output "scale_up_policy_arn" {
  value       = aws_autoscaling_policy.scale_up.arn
  description = "ARN of the scale up policy"
}

output "scale_down_policy_arn" {
  value       = aws_autoscaling_policy.scale_down.arn
  description = "ARN of the scale down policy"
}

output "cpu_target_tracking_policy_arn" {
  value       = aws_autoscaling_policy.cpu_target_tracking.arn
  description = "ARN of the CPU target tracking policy"
}

#Output Infrastructure Summary
output "flash_sale_infrastructure_summary" {
  value       = <<SUMMARY

=== Flash Sale E-commerce Infrastructure Summary ===
Environment: ${var.env}
Project: ${var.project}

Load Balancer URL: http://${aws_lb.main.dns_name}
Auto Scaling Group: ${aws_autoscaling_group.web.name}
  - Min Size: ${var.auto_scaling_group.min_size}
  - Max Size: ${var.auto_scaling_group.max_size}
  - Desired: ${var.auto_scaling_group.desired_capacity}

Database: ${data.terraform_remote_state.general.outputs.rds_endpoint}
Cache: ${data.terraform_remote_state.general.outputs.elasticache_endpoint != null ? data.terraform_remote_state.general.outputs.elasticache_endpoint : "DISABLED (FREE TIER)"}
CDN: ${data.terraform_remote_state.frontend.outputs.product_images_cloudfront_domain_name != null ? "https://${data.terraform_remote_state.frontend.outputs.product_images_cloudfront_domain_name}" : "DISABLED (FREE TIER)"}

Next Steps:
1. Deploy your application code to the instances
2. Configure SSL certificates for HTTPS
3. Set up monitoring and alerts
4. Test the auto scaling and scheduled scaling
5. Configure your domain name to point to the ALB

SUMMARY
  description = "Complete infrastructure summary for flash sale e-commerce"
}
