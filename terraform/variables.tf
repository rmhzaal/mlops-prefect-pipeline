variable "aws_region" {
  description = "AWS region to deploy into"
  type        = string
  default     = "eu-west-2"
}

variable "project_name" {
  description = "Short name used to tag and name resources for this project"
  type        = string
  default     = "mlops-prefect-pipeline"
}

variable "teams_webhook_url" {
  description = "Teams Workflows webhook URL"
  type        = string
  sensitive   = true
}


variable "vpc_id" {
  description = "VPC this project's AWS resources run in"
  type        = string
  default     = "vpc-0eef48c4b9394e521"
}

variable "public_subnet_ids" {
  description = "Public subnets (internet-reachable) — used for anything that needs inbound access, like the Prefect server"
  type        = list(string)
  default     = ["subnet-0e75b3f45ca58f6f1", "subnet-04eee9bd34d942c0e"]
}

variable "private_subnet_ids" {
  description = "Private subnets (outbound-only, via NAT) — used for the actual flow-run ECS tasks"
  type        = list(string)
  default     = ["subnet-08a82e45064221081", "subnet-01a625eabc209bbf9"]
}

variable "my_ip_cidrs" {
  description = "Public IPs allowed to reach the Prefect server (CIDR form), one per trusted network"
  type        = list(string)
  default     = []
}
