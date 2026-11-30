output "bucket_name" {
  description = "S3 bucket holding this project's data/model artifacts"
  value       = aws_s3_bucket.pipeline_data.bucket
}

output "teams_webhook_secret_name" {
  description = "Secrets Manager secret holding the Teams webhook URL"
  value       = aws_secretsmanager_secret.teams_webhook.name
}

output "prefect_server_url" {
  description = "Stable URL for the Prefect server, via the ALB"
  value       = "http://${aws_lb.prefect_server.dns_name}"
}

output "flow_ecr_repository_url" {
  value = aws_ecr_repository.flow.repository_url
}
