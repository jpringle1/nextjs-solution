locals {
  function_name = "convert-img-to-webp"
  website_bucket_name = "pringle-website-bucket"
  bucket_name_uploads = "uploads-bucket"
  bucket_name_gallery = "gallery-bucket"
  bucket_tags = {
    "Project" = "PringleSolution"
    "Owner"   = "Joe Pringle"
  }
}


###-------------------------------------------------

# sns and sqs

resource "aws_sqs_queue" "queue" {
  name = "pringle-queue"
}

resource "aws_sns_topic" "topic" {
  name = "pringle-topic"
}

data "aws_iam_policy_document" "sqs_allow_sns" {
  statement {
    effect = "Allow"

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    actions   = ["sqs:SendMessage"]
    resources = [aws_sqs_queue.queue.arn]

    condition {
      test     = "ArnEquals"
      variable = "aws:SourceArn"
      values   = [aws_sns_topic.topic.arn]
    }
  }
}

resource "aws_lambda_event_source_mapping" "sqs_to_lambda" { # poll sqs for messages, forward any messages to lambda
  event_source_arn = aws_sqs_queue.queue.arn
  function_name    = aws_lambda_function.lambdaFunction.arn
  batch_size       = 10
}

resource "aws_sqs_queue_policy" "queue_policy" {
  queue_url = aws_sqs_queue.queue.id
  policy    = data.aws_iam_policy_document.sqs_allow_sns.json
}

###-------------------------------------------------
# lambda // TODO: scramble the below data


data "archive_file" "lambda_zip" {
  type        = "zip"
  source_file = "${path.module}/${function_name}.py"
  output_path = "${path.module}/build/${function_name}.zip"
}

resource "aws_iam_role" "lambda_exec" {
  name = "${local.function_name}-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "lambda.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "basic_execution" {
  role       = aws_iam_role.lambda_exec.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_lambda_function" "lambdaFunction" {
  function_name = local.function_name
  role          = aws_iam_role.lambda_exec.arn
  runtime       = "python3.12"
  handler       = "lambda_function.lambda_handler"

  filename         = data.archive_file.lambda_zip.output_path
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256
}

resource "aws_lambda_function_url" "url" {
  function_name      = aws_lambda_function.lambdaFunction.function_name
  authorization_type = "NONE"
}


# SNS subscription - Lambda subscribes to this topic
resource "aws_sns_topic_subscription" "lambda" {
  topic_arn = aws_sns_topic.topic.arn
  protocol  = "lambda"
  endpoint  = aws_lambda_function.lambdaFunction.arn
}

# Permission for SNS to invoke Lambda
resource "aws_lambda_permission" "sns_invoke" {
  statement_id  = "AllowSNSInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.notifier.function_name
  principal     = "sns.amazonaws.com" // TODO: set this to localstac
  source_arn    = aws_sns_topic.topic.arn
}

# iam role
resource "aws_iam_role" "lambda_exec" {
  name = "lambda-handler-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "lambda.amazonaws.com" } # TODO: point to localstac
    }]
  })
}

resource "aws_iam_role_policy_attachment" "lambda_basic" {
  role       = aws_iam_role.lambda_exec.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

###-------------------------------------------------
# s3 main

  ## Bucket definitions
resource "aws_s3_bucket" "s3_bucket_gallery" {
  bucket = local.bucket_name_gallery
  tags   = local.bucket_tags
}

resource "aws_s3_bucket" "s3_bucket_uploads" {
  bucket = local.bucket_name_uploads
  tags   = local.bucket_tags
}

  ## ACLs

resource "aws_s3_bucket_acl" "s3_bucket_gallery" {
  bucket = aws_s3_bucket.s3_bucket_gallery
  acl    = "public-read"
}

resource "aws_s3_bucket_acl" "s3_bucket_uploads" {
  bucket = aws_s3_bucket.s3_bucket_uploads
  acl    = "public-read"
}

  ## Policies
resource "aws_s3_bucket_policy" "s3_bucket_gallery" {
  bucket = aws_s3_bucket.s3_bucket_gallery.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "PublicReadGetObject"
        Effect    = "Allow"
        Principal = "*"
        Action    = "s3:GetObject"
        Resource = [
          aws_s3_bucket.s3_bucket_gallery.arn,
          "${aws_s3_bucket.s3_bucket_gallery.arn}/*",
        ]
      },
    ]
  })
}

resource "aws_s3_bucket_policy" "s3_bucket_uploads" {
  bucket = aws_s3_bucket.s3_bucket_uploads.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "PublicReadGetObject"
        Effect    = "Allow"
        Principal = "*"
        Action    = "s3:GetObject"
        Resource = [
          aws_s3_bucket.s3_bucket_uploads.arn,
          "${aws_s3_bucket.s3_bucket_uploads.arn}/*",
        ]
      },
    ]
  })
}

#### s3 static website

resource "aws_s3_bucket" "s3_bucket" {
  bucket = local.website_bucket_name
  tags   = local.bucket_tags
}

resource "aws_s3_bucket_website_configuration" "s3_bucket" {
  bucket = aws_s3_bucket.s3_bucket.id

  index_document {
    suffix = "index.html"
  }

  error_document {
    key = "error.html"
  }
}

resource "aws_s3_bucket_acl" "s3_bucket" {
  bucket = aws_s3_bucket.s3_bucket.id
  acl    = "public-read"
}

resource "aws_s3_bucket_policy" "s3_bucket" {
  bucket = aws_s3_bucket.s3_bucket.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "PublicReadGetObject"
        Effect    = "Allow"
        Principal = "*"
        Action    = "s3:GetObject"
        Resource = [
          aws_s3_bucket.s3_bucket.arn,
          "${aws_s3_bucket.s3_bucket.arn}/*",
        ]
      },
    ]
  })
}

resource "aws_s3_object" "object_www" {
  depends_on   = [aws_s3_bucket.s3_bucket]
  for_each     = fileset("${path.root}", "*.html")
  bucket       = local.website_bucket_name
  key          = basename(each.value)
  source       = each.value
  etag         = filemd5("${each.value}")
  content_type = "text/html"
  acl          = "public-read"
}

resource "aws_s3_object" "object_assets" {
  depends_on = [aws_s3_bucket.s3_bucket]
  for_each   = fileset(path.module, "assets/*")
  bucket     = local.website_bucket_name
  key        = each.value
  source     = each.value
  etag       = filemd5("${each.value}")
  acl        = "public-read"
}