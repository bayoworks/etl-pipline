locals {
  project = var.project_name
}

# --- S3 bucket
resource "aws_s3_bucket" "etl_bucket" {
  bucket = var.bucket_name != "" ? var.bucket_name : "${local.project}-${random_id.bucket_id.hex}"
  acl    = "private"

  versioning {
    enabled = true
  }

  server_side_encryption_configuration {
    rule {
      apply_server_side_encryption_by_default {
        sse_algorithm = "AES256"
      }
    }
  }

  lifecycle_rule {
    enabled = true
    prefix  = "tmp/"
    expiration {
      days = 30
    }
  }
}

resource "random_id" "bucket_id" {
  byte_length = 4
}

# upload the dataset to S3 so Glue can read it
resource "aws_s3_bucket_object" "dataset" {
  bucket = aws_s3_bucket.etl_bucket.id
  key    = var.dataset_object_key
  source = var.dataset_local_path
}

# upload the Glue script to S3
resource "aws_s3_bucket_object" "glue_script" {
  bucket = aws_s3_bucket.etl_bucket.id
  key    = var.glue_script_s3_key
  source = var.glue_script_local_path
}

# --- IAM Role for Glue
data "aws_iam_policy_document" "glue_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["glue.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "glue_role" {
  name               = "${local.project}-glue-role"
  assume_role_policy = data.aws_iam_policy_document.glue_assume_role.json
}

# Attach a policy that allows S3 read/write, CloudWatch logs, and Glue basics
resource "aws_iam_role_policy" "glue_policy" {
  name = "${local.project}-glue-policy"
  role = aws_iam_role.glue_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:ListBucket",
          "s3:DeleteObject"
        ]
        Resource = [
          aws_s3_bucket.etl_bucket.arn,
          "${aws_s3_bucket.etl_bucket.arn}/*"
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "glue:*"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "iam:PassRole"
        ]
        Resource = aws_iam_role.glue_role.arn
      }
    ]
  })
}

# --- Glue job
resource "aws_glue_job" "etl_job" {
  name     = var.glue_job_name
  role_arn = aws_iam_role.glue_role.arn

  command {
    name            = "glueetl"
    python_version  = "3"
    script_location = "s3://${aws_s3_bucket.etl_bucket.bucket}/${aws_s3_bucket_object.glue_script.key}"
  }

  default_arguments = {
  "--job-language" = "python"
  "--enable-metrics" = ""
  "--TempDir" = "s3://${aws_s3_bucket.etl_bucket.bucket}/tmp/"
  "--raw_s3_path" = "s3://${aws_s3_bucket.etl_bucket.bucket}/${aws_s3_bucket_object.dataset.key}"
  "--output_s3_prefix" = "s3://${aws_s3_bucket.etl_bucket.bucket}/cleaned/"
}

  max_retries       = 0
  glue_version      = "4.0" # adjust if needed in your region
  number_of_workers = 2
  worker_type       = "Standard"
  timeout           = 60
}

# Outputs
output "s3_bucket" {
  value = aws_s3_bucket.etl_bucket.bucket
}

output "dataset_s3_key" {
  value = aws_s3_bucket_object.dataset.key
}

output "glue_script_s3_key" {
  value = aws_s3_bucket_object.glue_script.key
}

output "glue_job_name" {
  value = aws_glue_job.etl_job.name
}
