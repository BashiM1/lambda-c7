# every token get_token.py mints lands here; the detector scans for unused ones
resource "aws_dynamodb_table" "token_tracking" {
  name         = "token-tracking"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "token_id"

  attribute {
    name = "token_id"
    type = "S"
  }
}

# the mark-token-used policy (UpdateItem on this table) lives in 01-iam.tf
