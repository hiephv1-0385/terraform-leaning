###################
# S3 Buckets
###################

# S3 bucket for product images
resource "aws_s3_bucket" "product_images" {
  bucket = "${var.project}-${var.env}-product-images"

  tags = {
    Name = "${var.project}-${var.env}-product-images"
    Type = "ProductImages"
  }
}

# S3 bucket for static assets - Only create if needed (multiple bucket support)
resource "aws_s3_bucket" "static_assets" {
  count  = length(var.s3_buckets) > 1 ? 1 : 0
  bucket = "${var.project}-${var.env}-static-assets"

  tags = {
    Name = "${var.project}-${var.env}-static-assets"
    Type = "StaticAssets"
  }
}

###################
# S3 Bucket Versioning
###################
resource "aws_s3_bucket_versioning" "product_images" {
  bucket = aws_s3_bucket.product_images.id
  versioning_configuration {
    status = var.s3_buckets.product_images.versioning_enabled ? "Enabled" : "Disabled"
  }
}

resource "aws_s3_bucket_versioning" "static_assets" {
  count  = length(aws_s3_bucket.static_assets) > 0 ? 1 : 0
  bucket = aws_s3_bucket.static_assets[0].id
  versioning_configuration {
    status = try(var.s3_buckets.static_assets.versioning_enabled, false) ? "Enabled" : "Disabled"
  }
}

###################
# S3 Bucket Encryption
###################
resource "aws_s3_bucket_server_side_encryption_configuration" "product_images" {
  bucket = aws_s3_bucket.product_images.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
    bucket_key_enabled = var.s3_buckets.product_images.encryption_enabled
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "static_assets" {
  count  = length(aws_s3_bucket.static_assets) > 0 ? 1 : 0
  bucket = aws_s3_bucket.static_assets[0].id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
    bucket_key_enabled = try(var.s3_buckets.static_assets.encryption_enabled, false)
  }
}

###################
# S3 Bucket Public Access Block
###################
resource "aws_s3_bucket_public_access_block" "product_images" {
  bucket = aws_s3_bucket.product_images.id

  block_public_acls       = !var.s3_buckets.product_images.public_read_enabled
  block_public_policy     = !var.s3_buckets.product_images.public_read_enabled
  ignore_public_acls      = !var.s3_buckets.product_images.public_read_enabled
  restrict_public_buckets = !var.s3_buckets.product_images.public_read_enabled
}

resource "aws_s3_bucket_public_access_block" "static_assets" {
  count  = length(aws_s3_bucket.static_assets) > 0 ? 1 : 0
  bucket = aws_s3_bucket.static_assets[0].id

  block_public_acls       = !try(var.s3_buckets.static_assets.public_read_enabled, false)
  block_public_policy     = !try(var.s3_buckets.static_assets.public_read_enabled, false)
  ignore_public_acls      = !try(var.s3_buckets.static_assets.public_read_enabled, false)
  restrict_public_buckets = !try(var.s3_buckets.static_assets.public_read_enabled, false)
}

# ALB logs bucket removed - not needed for FREE TIER

###################
# S3 Bucket CORS Configuration
###################
resource "aws_s3_bucket_cors_configuration" "product_images" {
  count = var.s3_buckets.product_images.cors_enabled ? 1 : 0

  bucket = aws_s3_bucket.product_images.id

  cors_rule {
    allowed_headers = ["*"]
    allowed_methods = ["GET", "HEAD"]
    allowed_origins = ["*"]
    expose_headers  = ["ETag"]
    max_age_seconds = 3000
  }
}

resource "aws_s3_bucket_cors_configuration" "static_assets" {
  count = length(aws_s3_bucket.static_assets) > 0 && try(var.s3_buckets.static_assets.cors_enabled, false) ? 1 : 0

  bucket = aws_s3_bucket.static_assets[0].id

  cors_rule {
    allowed_headers = ["*"]
    allowed_methods = ["GET", "HEAD"]
    allowed_origins = ["*"]
    expose_headers  = ["ETag"]
    max_age_seconds = 3000
  }
}

###################
# S3 Bucket Lifecycle Configuration
###################
resource "aws_s3_bucket_lifecycle_configuration" "product_images" {
  bucket = aws_s3_bucket.product_images.id

  rule {
    id     = "transition_to_ia"
    status = "Enabled"
    
    filter {
      prefix = ""
    }

    transition {
      days          = 30
      storage_class = "STANDARD_IA"
    }

    transition {
      days          = 90
      storage_class = "GLACIER"
    }

    noncurrent_version_transition {
      noncurrent_days = 30
      storage_class   = "STANDARD_IA"
    }

    noncurrent_version_expiration {
      noncurrent_days = 365
    }
  }
}

# ALB logs lifecycle configuration removed - not needed for FREE TIER
