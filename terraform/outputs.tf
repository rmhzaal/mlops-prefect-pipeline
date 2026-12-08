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

output "flow_task_role_arn" {
  value = aws_iam_role.flow_task.arn
}

output "flow_run_security_group_id" {
  value = aws_security_group.flow_run.id
}

output "ecs_task_execution_role_arn" {
  value = aws_iam_role.ecs_task_execution.arn
}

output "prefect_server_internal_url" {
  value = "http://${aws_lb.internal.dns_name}"
}
