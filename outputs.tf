output "topic_arn" {
  value = aws_sns_topic.topic.arn
}

output "queue_url" {
  value = aws_sqs_queue.queue.id
}

output "queue_arn" {
  value = aws_sqs_queue.queue.arn
}