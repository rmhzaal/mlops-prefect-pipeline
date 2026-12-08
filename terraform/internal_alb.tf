# Internal (non-internet-facing) ALB so flow run ECS tasks can reach the
# Prefect server without ever leaving the VPC. The existing ALB stays as
# the only public entry point, for your browser and the local worker.
resource "aws_security_group" "internal_alb" {
  name        = "${var.project_name}-internal-alb"
  description = "Allow flow run ECS tasks to reach the internal Prefect ALB"
  vpc_id      = var.vpc_id

  ingress {
    description     = "Flow run tasks calling the Prefect API internally"
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.flow_run.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Project = var.project_name }
}

resource "aws_lb" "internal" {
  name               = "prefect-internal-alb"
  internal           = true
  load_balancer_type = "application"
  security_groups    = [aws_security_group.internal_alb.id]
  subnets            = var.private_subnet_ids

  tags = { Project = var.project_name }
}

resource "aws_lb_listener" "internal" {
  load_balancer_arn = aws_lb.internal.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.prefect_internal.arn
  }
}

resource "aws_lb_target_group" "prefect_internal" {
  name        = "prefect-internal-tg"
  port        = 4200
  protocol    = "HTTP"
  vpc_id      = var.vpc_id
  target_type = "ip"

  health_check {
    path     = "/api/health"
    protocol = "HTTP"
    matcher  = "200"
  }

  tags = { Project = var.project_name }
}
