# soar alert fan-out. the email sub needs a one-time confirm click in the inbox.
resource "aws_sns_topic" "soar_alerts" {
  name = "soar-alerts"
}

resource "aws_sns_topic_subscription" "soar_email" {
  topic_arn = aws_sns_topic.soar_alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

# eventbridge scheduler (a schedule, not a rule) pokes the detector every 5 min
resource "aws_scheduler_schedule" "unused_token_check" {
  name = "unused-token-check"

  flexible_time_window {
    mode = "OFF"
  }

  schedule_expression = var.schedule_expression

  target {
    arn      = aws_lambda_function.detector.arn
    role_arn = aws_iam_role.scheduler.arn
  }
}

# the scheduler's trust policy + invoke-detector permission live in 01-iam.tf
