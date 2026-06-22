# group membership is what the pre-token trigger reads to decide scopes
resource "aws_cognito_user_group" "admin" {
  name         = "admin"
  user_pool_id = aws_cognito_user_pool.this.id
  description  = "python + node"
  precedence   = 1
}

resource "aws_cognito_user_group" "student" {
  name         = "student"
  user_pool_id = aws_cognito_user_pool.this.id
  description  = "node only"
  precedence   = 10
}

# permanent password + email_verified => CONFIRMED, no force-change, ready to sign in now
resource "aws_cognito_user" "admin1" {
  user_pool_id   = aws_cognito_user_pool.this.id
  username       = "admin1"
  password       = var.admin_password
  message_action = "SUPPRESS"

  attributes = {
    email          = var.recovery_email
    email_verified = "true"
  }
}

resource "aws_cognito_user" "student1" {
  user_pool_id   = aws_cognito_user_pool.this.id
  username       = "student1"
  password       = var.student_password
  message_action = "SUPPRESS"

  attributes = {
    email          = var.recovery_email
    email_verified = "true"
  }
}

resource "aws_cognito_user_in_group" "admin1" {
  user_pool_id = aws_cognito_user_pool.this.id
  group_name   = aws_cognito_user_group.admin.name
  username     = aws_cognito_user.admin1.username
}

resource "aws_cognito_user_in_group" "student1" {
  user_pool_id = aws_cognito_user_pool.this.id
  group_name   = aws_cognito_user_group.student.name
  username     = aws_cognito_user.student1.username
}
