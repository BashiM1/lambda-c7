# unused-token-detector (lessons f + g)
# soar step: scan token-tracking for tokens that were issued but never used,
# ask bedrock (claude) for a SOC-style incident summary, localise it to
# ja/fr/de (sim EU contract work), publish to sns, then mark the row alerted
# so we don't re-summarise the same token every 5 minutes.

import os
import json
from datetime import datetime, timezone, timedelta

import boto3

REGION = os.environ.get("AWS_REGION", "eu-west-1")
TABLE_NAME = os.environ["TABLE_NAME"]
TOPIC_ARN = os.environ["TOPIC_ARN"]
# eu inference profile — bare anthropic.* ids can't be invoked on-demand here
MODEL_ID = os.environ.get("BEDROCK_MODEL_ID", "eu.anthropic.claude-sonnet-4-6")
STALE_MINUTES = int(os.environ.get("STALE_MINUTES", "10"))

table = boto3.resource("dynamodb", region_name=REGION).Table(TABLE_NAME)
bedrock = boto3.client("bedrock-runtime", region_name=REGION)
sns = boto3.client("sns", region_name=REGION)


def ask_claude(prompt, max_tokens=1024):
    resp = bedrock.invoke_model(
        modelId=MODEL_ID,
        body=json.dumps({
            "anthropic_version": "bedrock-2023-05-31",
            "max_tokens": max_tokens,
            "messages": [{"role": "user", "content": prompt}],
        }),
    )
    payload = json.loads(resp["body"].read())
    return "".join(b.get("text", "") for b in payload.get("content", [])) or "(no content)"


def summarize(item):
    prompt = f"""You are a SOC analyst assistant. A Cognito user authenticated and a JWT was issued, but the token was never used within {STALE_MINUTES} minutes.

Event:
- user: {item.get('username')}
- token_id: {item.get('token_id')}
- issued_at: {item.get('issued_at')}
- used: {item.get('used')}

Provide:
1. Severity
2. Possible causes
3. Recommended analyst actions
4. A two-line executive summary

Keep it tight. You assist the analyst; you do not make the call."""
    return ask_claude(prompt)


def translate(summary):
    prompt = f"""Translate the security incident summary below into Japanese, French, and German for EU client delivery. Preserve the structure and headings. Start each translation with a header line naming the language.

---
{summary}
---"""
    return ask_claude(prompt, max_tokens=4096)


def lambda_handler(event, context):
    cutoff = datetime.now(timezone.utc) - timedelta(minutes=STALE_MINUTES)
    flagged = 0

    for item in table.scan().get("Items", []):
        if item.get("used") is not False or item.get("alerted"):
            continue
        try:
            issued = datetime.fromisoformat(item["issued_at"])
        except (KeyError, ValueError):
            continue
        if issued.tzinfo is None:
            issued = issued.replace(tzinfo=timezone.utc)
        if issued > cutoff:
            continue

        print(f"unused token: {item.get('username')} / {item.get('token_id')}")
        summary = summarize(item)
        translations = translate(summary)
        message = (
            f"unused token alert for {item.get('username')}\n\n"
            f"{summary}\n\n"
            f"--- translations (ja / fr / de) ---\n\n"
            f"{translations}"
        )

        sns.publish(
            TopicArn=TOPIC_ARN,
            Subject=f"unused token: {item.get('username')}"[:100],
            Message=message,
        )
        table.update_item(
            Key={"token_id": item["token_id"]},
            UpdateExpression="SET alerted = :a",
            ExpressionAttributeValues={":a": True},
        )
        flagged += 1

    print(f"done. {flagged} unused token(s) flagged.")
    return {"flagged": flagged}
