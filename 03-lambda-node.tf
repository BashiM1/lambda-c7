data "archive_file" "lambda_node" {
  type        = "zip"
  source_file = "${path.module}/src/node/index.js"
  output_path = "${path.module}/build/lambda_node.zip"
}

resource "aws_lambda_function" "node" {
  function_name    = "termina-node"
  role             = aws_iam_role.lambda_exec.arn
  runtime          = "nodejs20.x"
  handler          = "index.handler"
  filename         = data.archive_file.lambda_node.output_path
  source_code_hash = data.archive_file.lambda_node.output_base64sha256
  timeout          = 10

  # an x-token-id header makes this lambda flip used=true on the matching row
  environment {
    variables = {
      TABLE_NAME = aws_dynamodb_table.token_tracking.name
    }
  }
}
