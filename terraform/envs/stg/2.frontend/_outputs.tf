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
  value       = aws_s3_bucket.static_assets.bucket
  description = "Name of the static assets S3 bucket"
}

output "static_assets_bucket_arn" {
  value       = aws_s3_bucket.static_assets.arn
  description = "ARN of the static assets S3 bucket"
}

output "alb_logs_bucket_name" {
  value       = aws_s3_bucket.alb_logs.bucket
  description = "Name of the ALB logs S3 bucket"
}

output "alb_logs_bucket_arn" {
  value       = aws_s3_bucket.alb_logs.arn
  description = "ARN of the ALB logs S3 bucket"
}

#Output CloudFront Distributions
output "product_images_cloudfront_domain_name" {
  value       = aws_cloudfront_distribution.product_images.domain_name
  description = "Domain name of the product images CloudFront distribution"
}

output "product_images_cloudfront_distribution_id" {
  value       = aws_cloudfront_distribution.product_images.id
  description = "ID of the product images CloudFront distribution"
}

output "static_assets_cloudfront_domain_name" {
  value       = aws_cloudfront_distribution.static_assets.domain_name
  description = "Domain name of the static assets CloudFront distribution"
}

output "static_assets_cloudfront_distribution_id" {
  value       = aws_cloudfront_distribution.static_assets.id
  description = "ID of the static assets CloudFront distribution"
}

#Output CloudFront URLs
output "product_images_cdn_url" {
  value       = "https://${aws_cloudfront_distribution.product_images.domain_name}"
  description = "Full URL for product images CDN"
}

output "static_assets_cdn_url" {
  value       = "https://${aws_cloudfront_distribution.static_assets.domain_name}"
  description = "Full URL for static assets CDN"
}