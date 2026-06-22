data "archive_file" "lambda_python" {
  type        = "zip"
  source_file = "${path.module}/src/python/lambda_function.py"
  output_path = "${path.module}/build/lambda_python.zip"
}

resource "aws_lambda_function" "python" {
  function_name    = "termina-python"
  role             = aws_iam_role.lambda_exec.arn
  runtime          = "python3.12"
  handler          = "lambda_function.lambda_handler"
  filename         = data.archive_file.lambda_python.output_path
  source_code_hash = data.archive_file.lambda_python.output_base64sha256
  timeout          = 10

  # an x-token-id header makes this lambda flip used=true on the matching row
  environment {
    variables = {
      TABLE_NAME = aws_dynamodb_table.token_tracking.name
    }
  }
}
