###################
# CloudFront Resources - FREE TIER DISABLED
###################

# CloudFront Origin Access Control - Only create if CloudFront is enabled
resource "aws_cloudfront_origin_access_control" "product_images" {
  count                             = var.cloudfront.enabled ? 1 : 0
  name                              = "${var.project}-${var.env}-product-images-oac"
  description                       = "OAC for product images S3 bucket"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

resource "aws_cloudfront_origin_access_control" "static_assets" {
  count                             = var.cloudfront.enabled ? 1 : 0
  name                              = "${var.project}-${var.env}-static-assets-oac"
  description                       = "OAC for static assets S3 bucket"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

# CloudFront Distribution for Product Images - Only create if CloudFront is enabled
resource "aws_cloudfront_distribution" "product_images" {
  count = var.cloudfront.enabled ? 1 : 0
  origin {
    domain_name              = aws_s3_bucket.product_images.bucket_regional_domain_name
    origin_access_control_id = aws_cloudfront_origin_access_control.product_images[0].id
    origin_id                = "${var.project}-${var.env}-product-images-origin"
  }

  enabled             = var.cloudfront.enabled
  is_ipv6_enabled     = true
  comment             = "CloudFront distribution for product images"
  default_root_object = "index.html"
  price_class         = var.cloudfront.price_class

  default_cache_behavior {
    allowed_methods        = ["DELETE", "GET", "HEAD", "OPTIONS", "PATCH", "POST", "PUT"]
    cached_methods         = ["GET", "HEAD"]
    target_origin_id       = "${var.project}-${var.env}-product-images-origin"
    compress               = var.cloudfront.compress
    viewer_protocol_policy = var.cloudfront.viewer_protocol_policy

    forwarded_values {
      query_string = false
      headers      = ["Origin", "Access-Control-Request-Headers", "Access-Control-Request-Method"]

      cookies {
        forward = "none"
      }
    }

    min_ttl     = var.cloudfront.min_ttl
    default_ttl = var.cloudfront.default_ttl
    max_ttl     = var.cloudfront.max_ttl
  }

  # Cache behavior for product images with longer TTL
  ordered_cache_behavior {
    path_pattern           = "/images/*"
    allowed_methods        = ["GET", "HEAD", "OPTIONS"]
    cached_methods         = ["GET", "HEAD"]
    target_origin_id       = "${var.project}-${var.env}-product-images-origin"
    compress               = true
    viewer_protocol_policy = "redirect-to-https"

    forwarded_values {
      query_string = false
      cookies {
        forward = "none"
      }
    }

    min_ttl     = 0
    default_ttl = 86400    # 1 day
    max_ttl     = 31536000 # 1 year
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    cloudfront_default_certificate = true
  }

  tags = {
    Name = "${var.project}-${var.env}-product-images-cdn"
    Type = "ProductImages"
  }
}

###################
# CloudFront Distribution for Static Assets
###################
resource "aws_cloudfront_distribution" "static_assets" {
  count = var.cloudfront.enabled ? 1 : 0
  origin {
    domain_name              = length(aws_s3_bucket.static_assets) > 0 ? aws_s3_bucket.static_assets[0].bucket_regional_domain_name : ""
    origin_access_control_id = aws_cloudfront_origin_access_control.static_assets[0].id
    origin_id                = "${var.project}-${var.env}-static-assets-origin"
  }

  enabled             = var.cloudfront.enabled
  is_ipv6_enabled     = true
  comment             = "CloudFront distribution for static assets"
  default_root_object = "index.html"
  price_class         = var.cloudfront.price_class

  default_cache_behavior {
    allowed_methods        = ["DELETE", "GET", "HEAD", "OPTIONS", "PATCH", "POST", "PUT"]
    cached_methods         = ["GET", "HEAD"]
    target_origin_id       = "${var.project}-${var.env}-static-assets-origin"
    compress               = var.cloudfront.compress
    viewer_protocol_policy = var.cloudfront.viewer_protocol_policy

    forwarded_values {
      query_string = false
      headers      = ["Origin", "Access-Control-Request-Headers", "Access-Control-Request-Method"]

      cookies {
        forward = "none"
      }
    }

    min_ttl     = var.cloudfront.min_ttl
    default_ttl = var.cloudfront.default_ttl
    max_ttl     = var.cloudfront.max_ttl
  }

  # Cache behavior for CSS and JS files
  ordered_cache_behavior {
    path_pattern           = "/assets/*"
    allowed_methods        = ["GET", "HEAD", "OPTIONS"]
    cached_methods         = ["GET", "HEAD"]
    target_origin_id       = "${var.project}-${var.env}-static-assets-origin"
    compress               = true
    viewer_protocol_policy = "redirect-to-https"

    forwarded_values {
      query_string = false
      cookies {
        forward = "none"
      }
    }

    min_ttl     = 0
    default_ttl = 86400    # 1 day
    max_ttl     = 31536000 # 1 year
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    cloudfront_default_certificate = true
  }

  tags = {
    Name = "${var.project}-${var.env}-static-assets-cdn"
    Type = "StaticAssets"
  }
}

###################
# S3 Bucket Policy for CloudFront
###################
data "aws_iam_policy_document" "product_images_policy" {
  statement {
    principals {
      type        = "Service"
      identifiers = ["cloudfront.amazonaws.com"]
    }

    actions = [
      "s3:GetObject",
    ]

    resources = [
      "${aws_s3_bucket.product_images.arn}/*",
    ]

    condition {
      test     = "StringEquals"
      variable = "AWS:SourceArn"
      values   = var.cloudfront.enabled ? [aws_cloudfront_distribution.product_images[0].arn] : []
    }
  }
}

resource "aws_s3_bucket_policy" "product_images" {
  bucket = aws_s3_bucket.product_images.id
  policy = data.aws_iam_policy_document.product_images_policy.json

  depends_on = [aws_s3_bucket_public_access_block.product_images]
}

data "aws_iam_policy_document" "static_assets_policy" {
  statement {
    principals {
      type        = "Service"
      identifiers = ["cloudfront.amazonaws.com"]
    }

    actions = [
      "s3:GetObject",
    ]

    resources = length(aws_s3_bucket.static_assets) > 0 ? [
      "${aws_s3_bucket.static_assets[0].arn}/*",
    ] : []

    condition {
      test     = "StringEquals"
      variable = "AWS:SourceArn"
      values   = var.cloudfront.enabled && length(aws_s3_bucket.static_assets) > 0 ? [aws_cloudfront_distribution.static_assets[0].arn] : []
    }
  }
}

resource "aws_s3_bucket_policy" "static_assets" {
  count  = var.cloudfront.enabled && length(aws_s3_bucket.static_assets) > 0 ? 1 : 0
  bucket = aws_s3_bucket.static_assets[0].id
  policy = data.aws_iam_policy_document.static_assets_policy.json

  depends_on = [aws_s3_bucket_public_access_block.static_assets]
}
