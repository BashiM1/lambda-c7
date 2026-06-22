data "archive_file" "detector" {
  type        = "zip"
  source_file = "${path.module}/src/detector/index.py"
  output_path = "${path.module}/build/detector.zip"
}

# the detector's role + bedrock/sns/dynamodb policy live in 01-iam.tf

# detector + ai enrichment: scan -> claude summary -> ja/fr/de translation -> sns
resource "aws_lambda_function" "detector" {
  function_name    = "unused-token-detector"
  role             = aws_iam_role.detector.arn
  runtime          = "python3.12"
  handler          = "index.lambda_handler"
  filename         = data.archive_file.detector.output_path
  source_code_hash = data.archive_file.detector.output_base64sha256
  timeout          = 120
  memory_size      = 256

  environment {
    variables = {
      TABLE_NAME       = aws_dynamodb_table.token_tracking.name
      TOPIC_ARN        = aws_sns_topic.soar_alerts.arn
      BEDROCK_MODEL_ID = var.bedrock_model_id
      STALE_MINUTES    = tostring(var.stale_minutes)
    }
  }
}
