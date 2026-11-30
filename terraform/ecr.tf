resource "aws_ecr_repository" "flow" {
  name                 = "${var.project_name}-flow"
  image_tag_mutability = "MUTABLE"
  force_delete         = true

  tags = { Project = var.project_name }
}
