output "python_url" {
  description = "Clickable URL for the Python endpoint"
  value       = "https://${aws_api_gateway_rest_api.termina.id}.execute-api.${var.region}.amazonaws.com/${aws_api_gateway_stage.prod.stage_name}/python"
}

output "node_url" {
  description = "Clickable URL for the Node endpoint"
  value       = "https://${aws_api_gateway_rest_api.termina.id}.execute-api.${var.region}.amazonaws.com/${aws_api_gateway_stage.prod.stage_name}/node"
}

# ----- cognito -----

output "user_pool_id" {
  description = "Cognito user pool id"
  value       = aws_cognito_user_pool.this.id
}

output "hosted_ui_domain" {
  description = "Hosted UI base url (authorize/token live under here)"
  value       = "https://${aws_cognito_user_pool_domain.this.domain}.auth.${var.region}.amazoncognito.com"
}

output "spa_client_id" {
  description = "lambda-app-client1 (no secret)"
  value       = aws_cognito_user_pool_client.spa.id
}

output "confidential_client_id" {
  description = "lambda-app-confidential1 (has secret)"
  value       = aws_cognito_user_pool_client.confidential.id
}

output "confidential_client_secret" {
  description = "secret for lambda-app-confidential1"
  value       = aws_cognito_user_pool_client.confidential.client_secret
  sensitive   = true
}

output "oauth_scopes" {
  description = "Custom scopes the methods enforce"
  value       = ["termina-api/python.invoke", "termina-api/node.invoke"]
}

# paste in a browser, log in, copy the ?code=... off the localhost redirect, exchange at /oauth2/token
output "authorize_url_spa" {
  description = "SPA auth-code login URL (requests both scopes; trigger decides what you keep)"
  value       = "https://${aws_cognito_user_pool_domain.this.domain}.auth.${var.region}.amazoncognito.com/oauth2/authorize?client_id=${aws_cognito_user_pool_client.spa.id}&response_type=code&scope=openid+termina-api/python.invoke+termina-api/node.invoke&redirect_uri=https://localhost"
}

# ----- soar (lessons f + g) -----

output "token_table" {
  description = "DynamoDB table get_token.py writes to"
  value       = aws_dynamodb_table.token_tracking.name
}

output "detector_function" {
  description = "unused-token detector lambda (run it manually to fire the soar pipeline)"
  value       = aws_lambda_function.detector.function_name
}

output "soar_topic_arn" {
  description = "SNS topic the detector publishes ai summaries to"
  value       = aws_sns_topic.soar_alerts.arn
}
