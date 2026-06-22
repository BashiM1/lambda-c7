# all iam roles, trust policies and inline/attached permissions live here.
# the things that *use* these roles (lambdas, the scheduler, the dynamodb table)
# stay in their own feature files and just reference these by address.

# ---------------------------------------------------------------------------
# shared lambda execution role  (termina-python / termina-node / termina-pretoken)
# ---------------------------------------------------------------------------

data "aws_iam_policy_document" "lambda_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "lambda_exec" {
  name               = "lambda-exec-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role.json
}

# cloudwatch logs (create group/stream + put events)
resource "aws_iam_role_policy_attachment" "lambda_basic_execution" {
  role       = aws_iam_role.lambda_exec.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

# lets the api lambdas (python/node) flip used=true when called with an x-token-id header.
# pretoken shares this same exec role but never touches dynamodb.
resource "aws_iam_role_policy" "lambda_mark_used" {
  name = "mark-token-used"
  role = aws_iam_role.lambda_exec.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = "dynamodb:UpdateItem"
      Resource = aws_dynamodb_table.token_tracking.arn
    }]
  })
}

# ---------------------------------------------------------------------------
# soar detector role
# its own role (not the shared lambda_exec) — it needs bedrock + sns + a
# dynamodb scan, none of which the api lambdas should carry.
# ---------------------------------------------------------------------------

resource "aws_iam_role" "detector" {
  name               = "unused-token-detector-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role.json
}

resource "aws_iam_role_policy_attachment" "detector_basic_execution" {
  role       = aws_iam_role.detector.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_iam_role_policy" "detector" {
  name = "detector-soar"
  role = aws_iam_role.detector.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "readWriteTokens"
        Effect   = "Allow"
        Action   = ["dynamodb:Scan", "dynamodb:UpdateItem"]
        Resource = aws_dynamodb_table.token_tracking.arn
      },
      {
        # invoking via the eu inference profile fans out across regions,
        # so "*" keeps the cross-region foundation-model arns simple for the lab
        Sid      = "invokeBedrock"
        Effect   = "Allow"
        Action   = "bedrock:InvokeModel"
        Resource = "*"
      },
      {
        Sid      = "publishAlerts"
        Effect   = "Allow"
        Action   = "sns:Publish"
        Resource = aws_sns_topic.soar_alerts.arn
      },
    ]
  })
}

# ---------------------------------------------------------------------------
# eventbridge scheduler role
# the scheduler assumes this to invoke the detector (scheduler targets use a
# role, not a resource-based lambda permission like the old events rules did)
# ---------------------------------------------------------------------------

data "aws_iam_policy_document" "scheduler_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["scheduler.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "scheduler" {
  name               = "unused-token-check-role"
  assume_role_policy = data.aws_iam_policy_document.scheduler_assume_role.json
}

resource "aws_iam_role_policy" "scheduler" {
  name = "invoke-detector"
  role = aws_iam_role.scheduler.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = "lambda:InvokeFunction"
      Resource = aws_lambda_function.detector.arn
    }]
  })
}
