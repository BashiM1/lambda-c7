variable "region" {
  description = "AWS region"
  type        = string
  default     = "eu-west-1"
}

# ----- soar / bedrock tunables (safe defaults; override in terraform.tfvars if needed) -----

variable "bedrock_model_id" {
  description = "Bedrock model / inference-profile id the detector invokes. eu-west-1 needs the eu. cross-region inference profile, not the bare anthropic.* id."
  type        = string
  default     = "eu.anthropic.claude-sonnet-4-6"
}

variable "stale_minutes" {
  description = "How old (in minutes) an unused token must be before the detector flags it."
  type        = number
  default     = 10
}

variable "schedule_expression" {
  description = "EventBridge Scheduler cadence for the detector."
  type        = string
  default     = "rate(5 minutes)"
}

# ----- secrets: no defaults, supplied via terraform.tfvars (gitignored) or TF_VAR_* env vars -----

variable "alert_email" {
  description = "Email subscribed to the soar-alerts SNS topic."
  type        = string
  sensitive   = true
}

variable "admin_password" {
  description = "Permanent password for the admin1 Cognito user."
  type        = string
  sensitive   = true
}

variable "student_password" {
  description = "Permanent password for the student1 Cognito user."
  type        = string
  sensitive   = true
}

variable "recovery_email" {
  description = "Email attribute / recovery address for the Cognito users."
  type        = string
  sensitive   = true
}
