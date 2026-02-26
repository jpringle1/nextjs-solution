import boto3

def lambda_handler(event, context):
    s3 = boto3.client('s3')
    bucket_name = "gallery-bucket"
    file_key = "test.md"
    file_content = "This is a test file created by Lambda."

    s3.put_object(
        Bucket=bucket_name,
        Key=file_key,
        Body=file_content.encode("utf-8"),
        ContentType="text/markdown"
    )

    return {
        "statusCode": 200,
        "body": f"File {file_key} created in bucket {bucket_name}."
    }