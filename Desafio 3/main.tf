terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

variable "bucket_name" {
  description = "Nome do bucket S3 que hospeda o front-end."
  type        = string
  default     = "app-frontend-cliente"
}

variable "localstack_endpoint" {
  description = "Endpoint do LocalStack."
  type        = string
  default     = "http://s3.localhost.localstack.cloud:4566"
}

provider "aws" {
  access_key = "test"
  secret_key = "test"
  region     = "us-east-1"

  s3_use_path_style           = true
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true

  endpoints {
    s3 = var.localstack_endpoint
  }
}

resource "aws_s3_bucket" "site" {
  bucket = var.bucket_name
}

resource "aws_s3_bucket_public_access_block" "site" {
  bucket = aws_s3_bucket.site.id

  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}

resource "aws_s3_bucket_policy" "public_read" {
  bucket = aws_s3_bucket.site.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "PublicReadGetObject"
        Effect    = "Allow"
        Principal = "*"
        Action    = "s3:GetObject"
        Resource  = "${aws_s3_bucket.site.arn}/*"
      }
    ]
  })

  depends_on = [aws_s3_bucket_public_access_block.site]
}

resource "aws_s3_bucket_website_configuration" "site" {
  bucket = aws_s3_bucket.site.id

  index_document {
    suffix = "index.html"
  }

  error_document {
    key = "index.html"
  }
}

resource "aws_s3_object" "index_html" {
  bucket       = aws_s3_bucket.site.id
  key          = "index.html"
  source       = "${path.module}/index.html"
  content_type = "text/html"
  etag         = filemd5("${path.module}/index.html")
}

resource "aws_s3_object" "style_css" {
  bucket       = aws_s3_bucket.site.id
  key          = "style.css"
  source       = "${path.module}/style.css"
  content_type = "text/css"
  etag         = filemd5("${path.module}/style.css")
}

resource "aws_s3_object" "script_js" {
  bucket       = aws_s3_bucket.site.id
  key          = "script.js"
  source       = "${path.module}/script.js"
  content_type = "application/javascript"
  etag         = filemd5("${path.module}/script.js")
}

output "bucket_name" {
  description = "Nome do bucket criado."
  value       = aws_s3_bucket.site.id
}

output "site_url" {
  description = "URL de acesso ao site hospedado no LocalStack."
  value       = "http://${aws_s3_bucket.site.id}.s3-website.localhost.localstack.cloud:4566"
}