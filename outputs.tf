output "topic_arn" {
  value = aws_sns_topic.topic.arn
}

output "queue_url" {
  value = aws_sqs_queue.queue.id
}

output "queue_arn" {
  value = aws_sqs_queue.queue.arn
}

output "function_name" {
  value = aws_lambda_function.fn.function_name
}

output "function_url" {
  value = aws_lambda_function_url.url.function_url
}