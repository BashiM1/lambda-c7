const { DynamoDBClient, UpdateItemCommand } = require("@aws-sdk/client-dynamodb");

const TABLE_NAME = process.env.TABLE_NAME;
const ddb = new DynamoDBClient({});

// caller can pass -H "x-token-id: <id>" to flip the tracking row to used=true
async function markUsed(event) {
    if (!TABLE_NAME) return;
    const headers = event.headers || {};
    const key = Object.keys(headers).find((k) => k.toLowerCase() === "x-token-id");
    if (!key) return;
    try {
        await ddb.send(new UpdateItemCommand({
            TableName: TABLE_NAME,
            Key: { token_id: { S: headers[key] } },
            UpdateExpression: "SET #u = :v",
            ExpressionAttributeNames: { "#u": "used" },
            ExpressionAttributeValues: { ":v": { BOOL: true } },
        }));
    } catch (e) {
        console.log("markUsed failed:", e);
    }
}

exports.handler = async (event) => {
    console.log("Incoming event:", JSON.stringify(event));

    await markUsed(event);

    const name = event.queryStringParameters?.name || "Bash";

    const response = {
        message: `HELLO ${name.toUpperCase()} FROM NODE!`,
    };

    console.log("Response:", JSON.stringify(response));

    return {
        statusCode: 200,
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(response),
    };
};
