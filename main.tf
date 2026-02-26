locals {
  function_name       = "convert-img-to-webp"
  website_bucket_name = "pringle-website-bucket"
  bucket_name_uploads = "uploads-bucket"
  bucket_name_gallery = "gallery-bucket"
  bucket_tags = {
    "Project" = "PringleSolution"
    "Owner"   = "Joe Pringle"
  }
}

# main resources ------------------
resource "aws_sqs_queue" "queue" {
  name = "pringle-queue"
}

resource "aws_sns_topic" "topic" {
  name = "pringle-topic"
}

resource "aws_s3_bucket" "s3_bucket_gallery" {
  bucket = local.bucket_name_gallery
  tags   = local.bucket_tags
}

resource "aws_s3_bucket" "s3_bucket_uploads" {
  bucket = local.bucket_name_uploads
  tags   = local.bucket_tags
}

resource "aws_lambda_function" "lambdaFunction" {
  function_name = local.function_name
  role          = aws_iam_role.lambda_exec.arn
  runtime       = "python3.12"
  handler       = "lambda_function.lambda_handler"
  filename = aws_s3_bucket.s3_bucket_uploads.bucket
  s3_key = "lambda-code.zip"

  # filename         = data.archive_file.lambda_zip.output_path //not sure what to do with these. they are vestigial from when the lambda saved to a file. i dont think i'd need these now
  # source_code_hash = data.archive_file.lambda_zip.output_base64sha256
}


#Policies and roles -------------------------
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

resource "aws_sqs_queue_policy" "queue_policy" {
  queue_url = aws_sqs_queue.queue.id
  policy    = data.aws_iam_policy_document.sqs_allow_sns.json
}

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

## Lambda permissions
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

# set policy attachment of lambda
resource "aws_iam_role_policy_attachment" "lambda_basic" {
  role       = aws_iam_role.lambda_exec.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

# Permission for SNS to invoke Lambda
resource "aws_lambda_permission" "sns_invoke" {
  statement_id  = "AllowSNSInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.lambdaFunction.function_name
  principal     = "sns.amazonaws.com"
  source_arn    = aws_sns_topic.topic.arn
}

### middleware-------------------------------------------------

resource "aws_lambda_event_source_mapping" "sqs_to_lambda" { # poll sqs for messages, forward any messages to lambda
  event_source_arn = aws_sqs_queue.queue.arn
  function_name    = aws_lambda_function.lambdaFunction.arn
  batch_size       = 10
}

# SNS subscription - Lambda subscribes to this topic
resource "aws_sns_topic_subscription" "lambda" {
  topic_arn = aws_sns_topic.topic.arn
  protocol  = "lambda"
  endpoint  = aws_lambda_function.lambdaFunction.arn
}

# when an object is created in bucket, send notification to Topic
resource "aws_s3_bucket_notification" "uploads_notify" {
  bucket = aws_s3_bucket.s3_bucket_uploads.id

  topic {
    topic_arn = aws_sns_topic.topic.arn
    events    = ["s3:ObjectCreated:*"]
  }
}