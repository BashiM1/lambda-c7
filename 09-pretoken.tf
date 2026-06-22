data "archive_file" "pretoken" {
  type        = "zip"
  source_file = "${path.module}/src/pretoken/index.py"
  output_path = "${path.module}/build/pretoken.zip"
}

# reuses the same exec role as the api lambdas; it only needs cloudwatch logs
resource "aws_lambda_function" "pretoken" {
  function_name    = "termina-pretoken"
  role             = aws_iam_role.lambda_exec.arn
  runtime          = "python3.12"
  handler          = "index.lambda_handler"
  filename         = data.archive_file.pretoken.output_path
  source_code_hash = data.archive_file.pretoken.output_base64sha256
}

# lets the user pool invoke the trigger
resource "aws_lambda_permission" "cognito_invoke_pretoken" {
  statement_id  = "AllowCognitoInvokePretoken"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.pretoken.function_name
  principal     = "cognito-idp.amazonaws.com"
  source_arn    = aws_cognito_user_pool.this.arn
}
