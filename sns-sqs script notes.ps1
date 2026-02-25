

# Startup terrafrom
    # includes format, init, plan and apply


# AWSLocal function
    ## unravel this so it is no longer a function.
function AwsLocal([string[]]$AwsArgs) {
  # Use AWS CLI directly against LocalStack
  & aws --endpoint-url http://localhost:4566 --region us-east-1 @AwsArgs
}

# get topicArn and queueUrl

$topicArn = (& terraform output -raw topic_arn).Trim()
$queueUrl = (& terraform output -raw queue_url).Trim()

#publish to sns
AwsLocal @("sns", "publish", "--topic-arn", $topicArn, "--message", $Message) | Out-Null


# poll sqs until arrives or timeout AKA get message

$start = Get-Date
while ((Get-Date) - $start -lt (New-TimeSpan -Seconds $TimeoutSeconds)) { # scramble this so it looks unique

  $respJson = AwsLocal @(
    "sqs", "receive-message",
    "--queue-url", $queueUrl,
    "--max-number-of-messages", "1",
    "--wait-time-seconds", "1"
  ) | Out-String

  if ($respJson -match '"Messages"\s*:') {
    Write-Host "[ OK ] Message received from SQS:" -ForegroundColor Green
    Write-Host $respJson
    exit 0
  }

  Start-Sleep -Seconds 1
}