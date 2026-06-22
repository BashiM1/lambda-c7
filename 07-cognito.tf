data "aws_caller_identity" "current" {}

resource "aws_cognito_user_pool" "this" {
  name = "lambda-user-pool"

  user_pool_tier = "ESSENTIALS"

  # sign in with username (admin1 / student1); email is just for recovery + mfa mail
  auto_verified_attributes = ["email"]

  password_policy {
    minimum_length    = 8
    require_lowercase = true
    require_uppercase = true
    require_numbers   = true
    require_symbols   = true
  }

  # totp / authenticator app. optional for now so we can pull tokens without the enrollment dance.
  # flip to "ON" to force every user through totp setup at first hosted-ui login.
  mfa_configuration = "OPTIONAL"
  software_token_mfa_configuration {
    enabled = true
  }

  account_recovery_setting {
    recovery_mechanism {
      name     = "verified_email"
      priority = 1
    }
  }

  # we mint users in terraform, no self-signup
  admin_create_user_config {
    allow_admin_create_user_only = true
  }

  email_configuration {
    email_sending_account = "COGNITO_DEFAULT"
  }

  # per-user rbac: this trigger suppresses the python scope for non-admins
  lambda_config {
    pre_token_generation_config {
      lambda_arn     = aws_lambda_function.pretoken.arn
      lambda_version = "V2_0"
    }
  }
}

# classic hosted ui (managed_login_version 1) = the standard cognito landing page.
# this gives us /oauth2/authorize + /oauth2/token so custom scopes can travel.
resource "aws_cognito_user_pool_domain" "this" {
  domain                = "lambda-app-${data.aws_caller_identity.current.account_id}"
  user_pool_id          = aws_cognito_user_pool.this.id
  managed_login_version = 1
}

# declares the protected api and its two custom scopes.
# full scope strings: termina-api/python.invoke and termina-api/node.invoke
resource "aws_cognito_resource_server" "termina" {
  identifier   = "termina-api"
  name         = "termina-api"
  user_pool_id = aws_cognito_user_pool.this.id

  scope {
    scope_name        = "python.invoke"
    scope_description = "call the /python endpoint"
  }

  scope {
    scope_name        = "node.invoke"
    scope_description = "call the /node endpoint"
  }
}

# the spa: public client, no secret. auth code flow through the hosted ui.
resource "aws_cognito_user_pool_client" "spa" {
  name         = "lambda-app-client1"
  user_pool_id = aws_cognito_user_pool.this.id

  generate_secret = false

  allowed_oauth_flows_user_pool_client = true
  allowed_oauth_flows                  = ["code"]
  allowed_oauth_scopes = [
    "openid",
    "email",
    "profile",
    "termina-api/python.invoke",
    "termina-api/node.invoke",
  ]
  supported_identity_providers = ["COGNITO"]

  callback_urls = ["https://localhost", "https://oauth.pstmn.io/v1/callback"]
  logout_urls   = ["https://localhost"]

  explicit_auth_flows = [
    "ALLOW_USER_PASSWORD_AUTH",
    "ALLOW_USER_SRP_AUTH",
    "ALLOW_REFRESH_TOKEN_AUTH",
  ]

  # scopes must exist first
  depends_on = [aws_cognito_resource_server.termina]
}

# the confidential sibling: same config but WITH a client secret, so the token-exchange path
# that needs basic-auth / secret-hash can be exercised against the same users.
resource "aws_cognito_user_pool_client" "confidential" {
  name         = "lambda-app-confidential1"
  user_pool_id = aws_cognito_user_pool.this.id

  generate_secret = true

  allowed_oauth_flows_user_pool_client = true
  allowed_oauth_flows                  = ["code"]
  allowed_oauth_scopes = [
    "openid",
    "email",
    "profile",
    "termina-api/python.invoke",
    "termina-api/node.invoke",
  ]
  supported_identity_providers = ["COGNITO"]

  callback_urls = ["https://localhost", "https://oauth.pstmn.io/v1/callback"]
  logout_urls   = ["https://localhost"]

  explicit_auth_flows = [
    "ALLOW_USER_PASSWORD_AUTH",
    "ALLOW_USER_SRP_AUTH",
    "ALLOW_REFRESH_TOKEN_AUTH",
    "ALLOW_ADMIN_USER_PASSWORD_AUTH",
  ]

  depends_on = [aws_cognito_resource_server.termina]
}
