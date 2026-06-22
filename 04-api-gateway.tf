resource "aws_api_gateway_rest_api" "termina" {
  name = "termina"
}

resource "aws_api_gateway_resource" "python" {
  rest_api_id = aws_api_gateway_rest_api.termina.id
  parent_id   = aws_api_gateway_rest_api.termina.root_resource_id
  path_part   = "python"
}

resource "aws_api_gateway_resource" "node" {
  rest_api_id = aws_api_gateway_rest_api.termina.id
  parent_id   = aws_api_gateway_rest_api.termina.root_resource_id
  path_part   = "node"
}

resource "aws_api_gateway_authorizer" "cognito" {
  name            = "termina-cognito"
  type            = "COGNITO_USER_POOLS"
  rest_api_id     = aws_api_gateway_rest_api.termina.id
  provider_arns   = [aws_cognito_user_pool.this.arn]
  identity_source = "method.request.header.Authorization"
}

# scope-gated: needs an access token carrying termina-api/python.invoke
resource "aws_api_gateway_method" "python_get" {
  rest_api_id          = aws_api_gateway_rest_api.termina.id
  resource_id          = aws_api_gateway_resource.python.id
  http_method          = "GET"
  authorization        = "COGNITO_USER_POOLS"
  authorizer_id        = aws_api_gateway_authorizer.cognito.id
  authorization_scopes = ["termina-api/python.invoke"]
}

# scope-gated: needs an access token carrying termina-api/node.invoke
resource "aws_api_gateway_method" "node_get" {
  rest_api_id          = aws_api_gateway_rest_api.termina.id
  resource_id          = aws_api_gateway_resource.node.id
  http_method          = "GET"
  authorization        = "COGNITO_USER_POOLS"
  authorizer_id        = aws_api_gateway_authorizer.cognito.id
  authorization_scopes = ["termina-api/node.invoke"]
}

resource "aws_api_gateway_integration" "python" {
  rest_api_id             = aws_api_gateway_rest_api.termina.id
  resource_id             = aws_api_gateway_resource.python.id
  http_method             = aws_api_gateway_method.python_get.http_method
  integration_http_method = "POST"
  type                    = "AWS_PROXY"
  uri                     = aws_lambda_function.python.invoke_arn
}

resource "aws_api_gateway_integration" "node" {
  rest_api_id             = aws_api_gateway_rest_api.termina.id
  resource_id             = aws_api_gateway_resource.node.id
  http_method             = aws_api_gateway_method.node_get.http_method
  integration_http_method = "POST"
  type                    = "AWS_PROXY"
  uri                     = aws_lambda_function.node.invoke_arn
}

resource "aws_api_gateway_deployment" "termina" {
  rest_api_id = aws_api_gateway_rest_api.termina.id

  triggers = {
    redeploy = sha1(jsonencode([
      aws_api_gateway_resource.python.id,
      aws_api_gateway_resource.node.id,
      aws_api_gateway_method.python_get.id,
      aws_api_gateway_method.node_get.id,
      aws_api_gateway_integration.python.id,
      aws_api_gateway_integration.node.id,
      aws_api_gateway_authorizer.cognito.id,
      aws_api_gateway_method.python_get.authorization_scopes,
      aws_api_gateway_method.node_get.authorization_scopes,
    ]))
  }

  lifecycle {
    create_before_destroy = true
  }

  depends_on = [
    aws_api_gateway_integration.python,
    aws_api_gateway_integration.node,
  ]
}

resource "aws_api_gateway_stage" "prod" {
  rest_api_id   = aws_api_gateway_rest_api.termina.id
  deployment_id = aws_api_gateway_deployment.termina.id
  stage_name    = "prod"
}
