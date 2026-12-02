# Security group for the flow's ECS tasks. These are short-lived batch
# jobs, not a server — nothing needs to connect in, so no ingress rule at
# all. They still need outbound access (to reach S3, Secrets Manager, and
# CloudWatch Logs via the NAT Gateway from the private subnets).
resource "aws_security_group" "flow_run" {
  name        = "${var.project_name}-flow-run"
  description = "Outbound-only SG for Prefect flow run ECS tasks"
  vpc_id      = var.vpc_id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Project = var.project_name }
}

# IAM role the flow's CONTAINER itself assumes at runtime (distinct from
# the execution role, which is used by the ECS agent to pull the image and
# write logs, not by your code). This is what lets pipeline.py's boto3
# calls succeed without using your personal credentials.
resource "aws_iam_role" "flow_task" {
  name = "${var.project_name}-flow-task-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ecs-tasks.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })

  tags = { Project = var.project_name }
}

# Least-privilege: only the specific S3 actions on the specific bucket,
# and only secretsmanager:GetSecretValue on the specific webhook secret.
resource "aws_iam_role_policy" "flow_task_permissions" {
  name = "${var.project_name}-flow-task-policy"
  role = aws_iam_role.flow_task.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["s3:PutObject", "s3:GetObject"]
        Resource = "${aws_s3_bucket.pipeline_data.arn}/*"
      },
      {
        Effect   = "Allow"
        Action   = "secretsmanager:GetSecretValue"
        Resource = aws_secretsmanager_secret.teams_webhook.arn
      }
    ]
  })
}
