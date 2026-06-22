import json
import os
from datetime import datetime

import boto3

TABLE_NAME = os.environ.get("TABLE_NAME")
_table = boto3.resource("dynamodb").Table(TABLE_NAME) if TABLE_NAME else None


def mark_used(event):
    # caller can pass -H "x-token-id: <id>" to flip the tracking row to used=true
    if not _table:
        return
    headers = event.get("headers") or {}
    token_id = next((v for k, v in headers.items() if k.lower() == "x-token-id"), None)
    if not token_id:
        return
    try:
        _table.update_item(
            Key={"token_id": token_id},
            UpdateExpression="SET #u = :v",
            ExpressionAttributeNames={"#u": "used"},
            ExpressionAttributeValues={":v": True},
        )
    except Exception as e:
        print("mark_used failed:", e)


def lambda_handler(event, context):
    print("Incoming event:", json.dumps(event))

    mark_used(event)

    name = (event.get("queryStringParameters") or {}).get("name", "Bash")

    response = {
        "message": f"Hello {name} from Python!",
        "timestamp": datetime.utcnow().isoformat()
    }

    print("Response:", json.dumps(response))

    return {
        "statusCode": 200,
        "headers": {"Content-Type": "application/json"},
        "body": json.dumps(response)
    }
