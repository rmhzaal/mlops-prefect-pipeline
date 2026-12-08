# Security group for the flow's ECS tasks. These are short-lived batch
# jobs, not a server nothing needs to connect in, so no ingress rule at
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

# The standard ECS execution-role managed policy covers logs:CreateLogStream
# and logs:PutLogEvents into an EXISTING log group (that's how the Prefect
# server's own logging already works, its log group was pre-created by
# Terraform). It does not cover logs:CreateLogGroup, which is specifically
# what's needed here since configure_cloudwatch_logs=true on the flow's
# work pool creates its log group on the fly rather than ahead of time.
resource "aws_iam_role_policy" "ecs_task_execution_logs" {
  name = "${var.project_name}-ecs-task-execution-logs"
  role = aws_iam_role.ecs_task_execution.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = "logs:CreateLogGroup"
      Resource = "arn:aws:logs:${var.aws_region}:${data.aws_caller_identity.current.account_id}:log-group:prefect*"
    }]
  })
}

# Lets us open an interactive shell into a running flow-run task for
# diagnostics (ECS Exec), via AWS Systems Manager Session Manager.
resource "aws_iam_role_policy" "flow_task_exec" {
  name = "${var.project_name}-flow-task-exec-policy"
  role = aws_iam_role.flow_task.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "ssmmessages:CreateControlChannel",
        "ssmmessages:CreateDataChannel",
        "ssmmessages:OpenControlChannel",
        "ssmmessages:OpenDataChannel"
      ]
      Resource = "*"
    }]
  })
}
