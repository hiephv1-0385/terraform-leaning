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

# S3 bucket for static assets
resource "aws_s3_bucket" "static_assets" {
  bucket = "${var.project}-${var.env}-static-assets"

  tags = {
    Name = "${var.project}-${var.env}-static-assets"
    Type = "StaticAssets"
  }
}

# S3 bucket for ALB access logs
resource "aws_s3_bucket" "alb_logs" {
  bucket = "${var.project}-${var.env}-alb-logs"

  tags = {
    Name = "${var.project}-${var.env}-alb-logs"
    Type = "ALBLogs"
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
  bucket = aws_s3_bucket.static_assets.id
  versioning_configuration {
    status = var.s3_buckets.static_assets.versioning_enabled ? "Enabled" : "Disabled"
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
  bucket = aws_s3_bucket.static_assets.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
    bucket_key_enabled = var.s3_buckets.static_assets.encryption_enabled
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
  bucket = aws_s3_bucket.static_assets.id

  block_public_acls       = !var.s3_buckets.static_assets.public_read_enabled
  block_public_policy     = !var.s3_buckets.static_assets.public_read_enabled
  ignore_public_acls      = !var.s3_buckets.static_assets.public_read_enabled
  restrict_public_buckets = !var.s3_buckets.static_assets.public_read_enabled
}

resource "aws_s3_bucket_public_access_block" "alb_logs" {
  bucket = aws_s3_bucket.alb_logs.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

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
  count = var.s3_buckets.static_assets.cors_enabled ? 1 : 0

  bucket = aws_s3_bucket.static_assets.id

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

resource "aws_s3_bucket_lifecycle_configuration" "alb_logs" {
  bucket = aws_s3_bucket.alb_logs.id

  rule {
    id     = "delete_old_logs"
    status = "Enabled"

    expiration {
      days = 90
    }
  }
}