locals {
  # Use explicit aliases when set; otherwise derive from dns_record_name so SSL/DNS stay in sync.
  cloudfront_aliases = length(var.cloudfront_aliases) > 0 ? var.cloudfront_aliases : (
    var.dns_record_name != "" ? [var.dns_record_name] : []
  )
}

check "acm_certificate_with_custom_domain" {
  assert {
    condition     = length(local.cloudfront_aliases) == 0 || var.acm_certificate_arn != null
    error_message = "acm_certificate_arn must be set when cloudfront_aliases or dns_record_name configures a custom domain."
  }
}

/*
module "cloudfront" {
  source = "../modules/cloudfront"

  application = var.application
  environment = var.environment

  bucket_name       = var.bucket_name
  force_destroy     = var.force_destroy
  enable_versioning = var.enable_versioning

  aliases             = local.cloudfront_aliases
  acm_certificate_arn = var.acm_certificate_arn
  enable_spa_routing  = var.enable_spa_routing

  tags = {
    Component = "cloudfront"
  }
}
*/

# --- S3 Direct Static Website Hosting (Without CloudFront) ---

resource "aws_s3_bucket" "frontend_website" {
  bucket        = var.bucket_name != "" && var.bucket_name != null ? var.bucket_name : "${var.application}-${var.environment}-frontend"
  force_destroy = var.force_destroy

  tags = {
    Component = "frontend-s3-website"
  }
}

resource "aws_s3_bucket_public_access_block" "frontend_website" {
  bucket = aws_s3_bucket.frontend_website.id

  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}

resource "aws_s3_bucket_website_configuration" "frontend_website" {
  bucket = aws_s3_bucket.frontend_website.id

  index_document {
    suffix = "index.html"
  }

  error_document {
    key = "index.html"
  }
}

resource "time_sleep" "wait_for_public_access" {
  depends_on      = [aws_s3_bucket_public_access_block.frontend_website]
  create_duration = "10s"
}

resource "aws_s3_bucket_policy" "frontend_website" {
  bucket = aws_s3_bucket.frontend_website.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "PublicReadGetObject"
        Effect    = "Allow"
        Principal = "*"
        Action    = "s3:GetObject"
        Resource  = "${aws_s3_bucket.frontend_website.arn}/*"
      }
    ]
  })

  depends_on = [time_sleep.wait_for_public_access]
}

# -----------------------------------------------------------

module "route53" {
  source = "../modules/route53"

  application = var.application
  environment = var.environment

  zone_name     = var.dns_zone_name
  zone_id       = var.route53_zone_id
  force_destroy = var.dns_zone_force_destroy

  records = []

  /*
  records = var.dns_record_name != "" ? [
    {
      name = var.dns_record_name
      type = "A"
      alias = {
        name    = module.cloudfront.domain_name
        zone_id = module.cloudfront.hosted_zone_id
      }
    },
    {
      name = var.dns_record_name
      type = "AAAA"
      alias = {
        name    = module.cloudfront.domain_name
        zone_id = module.cloudfront.hosted_zone_id
      }
    },
  ] : []
  */

  tags = {
    Component = "route53"
  }
}

