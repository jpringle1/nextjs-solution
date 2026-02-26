import json

def lambda_handler(event, context):
    # Works with Lambda Function URL (event['body'] is typically a JSON string)
    body = event.get("body") or "{}"
    if isinstance(body, str):
        try:
            payload = json.loads(body)
        except json.JSONDecodeError:
            payload = {}
    elif isinstance(body, dict):
        payload = body
    else:
        payload = {}

    num1 = int(payload.get("num1", 0))
    num2 = int(payload.get("num2", 0))
    result = num1 * num2

    return {
        "statusCode": 200,
        "headers": {"content-type": "text/plain"},
        "body": f"The product of {num1} and {num2} is {result}",
    }
