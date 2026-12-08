resource "aws_security_group" "alb" {
  name        = "${var.project_name}-alb"
  description = "Allow HTTP access to the ALB from my trusted IPs"
  vpc_id      = var.vpc_id

  ingress {
    description = "Prefect UI/API via ALB"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = var.my_ip_cidrs
  }

  ingress {
    description     = "Allow flow run ECS tasks to report their state back to the Prefect API"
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

resource "aws_lb" "prefect_server" {
  name               = "${var.project_name}-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = var.public_subnet_ids

  tags = { Project = var.project_name }
}

resource "aws_lb_target_group" "prefect_server" {
  name        = "prefect-server-tg"
  port        = 4200
  protocol    = "HTTP"
  vpc_id      = var.vpc_id
  target_type = "ip"

  health_check {
    path                = "/api/health"
    matcher             = "200"
    interval            = 30
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }

  tags = { Project = var.project_name }
}

resource "aws_lb_listener" "prefect_server" {
  load_balancer_arn = aws_lb.prefect_server.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.prefect_server.arn
  }
}
