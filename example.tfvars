# TEMPLATE — this file IS committed (.gitignore keeps *.tfvars out but allows example.tfvars).
# copy it to terraform.tfvars and fill in real values; terraform.tfvars stays local/gitignored.
#
#   cp example.tfvars terraform.tfvars
#   # then edit terraform.tfvars
#
# (or skip the file entirely and use TF_VAR_* env vars)

# --- secrets (required: no defaults, terraform errors if unset) ---
alert_email      = "you@example.com"
admin_password   = "CHANGE-ME"
student_password = "CHANGE-ME"
recovery_email   = "recovery@example.com"

# --- (optional: defaults live in 12-variables.tf) ---
# bedrock_model_id    = "eu.anthropic.claude-sonnet-4-6"
# stale_minutes       = 10
# schedule_expression = "rate(5 minutes)"
