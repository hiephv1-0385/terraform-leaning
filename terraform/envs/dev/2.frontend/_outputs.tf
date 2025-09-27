output "aws_account_id" {
  value       = <<VALUE

  Check AWS Env:
    Project : "${var.project}" | Env: "${var.env}"
    AWS Account ID: "${data.aws_caller_identity.current.account_id}"
    AWS Account ARN: "${data.aws_caller_identity.current.arn}"
  VALUE
  description = "Show information about project, environment and account"
}

#Output S3 Buckets
output "product_images_bucket_name" {
  value       = aws_s3_bucket.product_images.bucket
  description = "Name of the product images S3 bucket"
}

output "product_images_bucket_arn" {
  value       = aws_s3_bucket.product_images.arn
  description = "ARN of the product images S3 bucket"
}

output "static_assets_bucket_name" {
  value       = length(aws_s3_bucket.static_assets) > 0 ? aws_s3_bucket.static_assets[0].bucket : null
  description = "Name of the static assets S3 bucket (null if not created)"
}

output "static_assets_bucket_arn" {
  value       = length(aws_s3_bucket.static_assets) > 0 ? aws_s3_bucket.static_assets[0].arn : null
  description = "ARN of the static assets S3 bucket (null if not created)"
}

# ALB logs bucket outputs removed - not needed for FREE TIER
output "alb_logs_bucket_name" {
  value       = null
  description = "ALB logs bucket disabled for FREE TIER"
}

output "alb_logs_bucket_arn" {
  value       = null
  description = "ALB logs bucket disabled for FREE TIER"
}

#Output CloudFront Distributions (only if enabled)
output "product_images_cloudfront_domain_name" {
  value       = var.cloudfront.enabled ? aws_cloudfront_distribution.product_images[0].domain_name : null
  description = "Domain name of the product images CloudFront distribution (null if disabled for FREE TIER)"
}

output "product_images_cloudfront_distribution_id" {
  value       = var.cloudfront.enabled ? aws_cloudfront_distribution.product_images[0].id : null
  description = "ID of the product images CloudFront distribution (null if disabled for FREE TIER)"
}

output "static_assets_cloudfront_domain_name" {
  value       = var.cloudfront.enabled ? aws_cloudfront_distribution.static_assets[0].domain_name : null
  description = "Domain name of the static assets CloudFront distribution (null if disabled for FREE TIER)"
}

output "static_assets_cloudfront_distribution_id" {
  value       = var.cloudfront.enabled ? aws_cloudfront_distribution.static_assets[0].id : null
  description = "ID of the static assets CloudFront distribution"
}

#Output CloudFront URLs (only if enabled)
output "product_images_cdn_url" {
  value       = var.cloudfront.enabled ? "https://${aws_cloudfront_distribution.product_images[0].domain_name}" : null
  description = "Full URL for product images CDN (null if disabled for FREE TIER)"
}

output "static_assets_cdn_url" {
  value       = var.cloudfront.enabled ? "https://${aws_cloudfront_distribution.static_assets[0].domain_name}" : null
  description = "Full URL for static assets CDN (null if disabled for FREE TIER)"
}
