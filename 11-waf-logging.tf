# note: data.aws_caller_identity.current is declared in 07-cognito.tf — reused here, not redeclared

resource "aws_cloudwatch_log_group" "waf" {
  name              = "aws-waf-logs-chewbacca"
  retention_in_days = 7
}

resource "aws_wafv2_web_acl_logging_configuration" "chewbacca" {
  log_destination_configs = [aws_cloudwatch_log_group.waf.arn]
  resource_arn            = aws_wafv2_web_acl.chewbacca.arn

  # the log group resource policy must exist before waf will attach logging
  depends_on = [aws_cloudwatch_log_resource_policy.waf]
}

resource "aws_cloudwatch_log_resource_policy" "waf" {
  policy_name     = "waf-log-delivery-chewbacca"
  policy_document = data.aws_iam_policy_document.waf_log_delivery.json
}

data "aws_iam_policy_document" "waf_log_delivery" {
  statement {
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["delivery.logs.amazonaws.com"]
    }

    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents",
    ]

    resources = [
      "arn:aws:logs:${var.region}:${data.aws_caller_identity.current.account_id}:log-group:aws-waf-logs-*:*",
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [data.aws_caller_identity.current.account_id]
    }

    condition {
      test     = "ArnLike"
      variable = "aws:SourceArn"
      values   = ["arn:aws:logs:${var.region}:${data.aws_caller_identity.current.account_id}:*"]
    }
  }
}
