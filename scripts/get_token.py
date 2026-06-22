# App Client MUST NOT have a client secret enabled — use the SPA client.
# export COGNITO_CLIENT_ID=$(terraform output -raw spa_client_id) before running.

import os
import boto3
import getpass
import uuid
from datetime import datetime, timezone

# =========================
# Configuration
# =========================

CLIENT_ID = os.environ.get("COGNITO_CLIENT_ID", "")
REGION = os.environ.get("COGNITO_REGION", "eu-west-1")

DYNAMODB_TABLE_NAME = "token-tracking"

if not CLIENT_ID:
    raise SystemExit("set COGNITO_CLIENT_ID (terraform output -raw spa_client_id)")

# =========================
# User Input
# =========================

username = input("Username: ")
password = getpass.getpass("Password: ")

# =========================
# AWS Clients
# =========================

client = boto3.client("cognito-idp", region_name=REGION)

dynamodb = boto3.resource("dynamodb", region_name=REGION)
table = dynamodb.Table(DYNAMODB_TABLE_NAME)

try:
    response = client.initiate_auth(
        ClientId=CLIENT_ID,
        AuthFlow="USER_PASSWORD_AUTH",
        AuthParameters={
            "USERNAME": username,
            "PASSWORD": password
        }
    )

    # =========================
    # Handle NEW PASSWORD Challenge
    # =========================

    if response.get("ChallengeName") == "NEW_PASSWORD_REQUIRED":
        print("\nCognito requires a new permanent password for this user.")
        new_password = getpass.getpass("New Password: ")

        response = client.respond_to_auth_challenge(
            ClientId=CLIENT_ID,
            ChallengeName="NEW_PASSWORD_REQUIRED",
            Session=response["Session"],
            ChallengeResponses={
                "USERNAME": username,
                "NEW_PASSWORD": new_password
            }
        )

    # =========================
    # Handle SMS MFA Challenge
    # =========================

    if response.get("ChallengeName") == "SMS_MFA":
        code = input("Enter SMS MFA Code: ")

        response = client.respond_to_auth_challenge(
            ClientId=CLIENT_ID,
            ChallengeName="SMS_MFA",
            Session=response["Session"],
            ChallengeResponses={
                "USERNAME": username,
                "SMS_MFA_CODE": code
            }
        )

    # =========================
    # Handle Software Token MFA Challenge
    # =========================

    if response.get("ChallengeName") == "SOFTWARE_TOKEN_MFA":
        code = input("Enter authenticator app MFA Code: ")

        response = client.respond_to_auth_challenge(
            ClientId=CLIENT_ID,
            ChallengeName="SOFTWARE_TOKEN_MFA",
            Session=response["Session"],
            ChallengeResponses={
                "USERNAME": username,
                "SOFTWARE_TOKEN_MFA_CODE": code
            }
        )

    # =========================
    # Safety Check
    # =========================

    if "AuthenticationResult" not in response:
        print("\nAuthentication did not return tokens.")
        print("Cognito response was:\n")
        print(response)
        raise Exception("No AuthenticationResult returned by Cognito")

    # =========================
    # Extract Cognito Tokens
    # =========================

    auth = response["AuthenticationResult"]

    access_token = auth["AccessToken"]

    # =========================
    # Create Token Tracking Record
    # =========================

    token_id = str(uuid.uuid4())
    now = datetime.now(timezone.utc)

    table.put_item(
        Item={
            "token_id": token_id,
            "username": username,
            "issued_at": now.isoformat(),
            "issued_at_epoch": int(now.timestamp()),
            "used": False
        },
        ConditionExpression="attribute_not_exists(token_id)"
    )

    # =========================
    # Output Values
    # =========================

    print("\n========== TOKENS ==========\n")

    print("Access Token:\n")
    print(access_token)

    print("\nToken Tracking ID:\n")
    print(token_id)

    print("\n========== COPY/PASTE VALUES ==========\n")

    print(f"ACCESS_TOKEN='{access_token}'")
    print(f"TOKEN_ID='{token_id}'")

    print("\n========== CURL HEADER VALUES ==========\n")

    # cognito authorizer wants the raw access token, no "Bearer" prefix.
    # x-token-id is what the api lambda uses to flip this row to used=true.
    print(f"-H \"Authorization: {access_token}\"")
    print(f"-H \"x-token-id: {token_id}\"")

    print("\n========== DYNAMODB RECORD CREATED ==========\n")

    print(f"Table: {DYNAMODB_TABLE_NAME}")
    print(f"token_id: {token_id}")
    print(f"username: {username}")
    print(f"issued_at: {now.isoformat()}")
    print("used: False")

    print("\n=============================================\n")

except Exception as e:
    print("\nAuthentication or DynamoDB Tracking Failed\n")
    print(str(e))