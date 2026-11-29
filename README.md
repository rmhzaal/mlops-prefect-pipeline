# MLOps Prefect Pipeline

Project 1 of a 7-project beginner MLOps curriculum: a small machine learning
pipeline, orchestrated with [Prefect](https://www.prefect.io/), deployed on
AWS infrastructure built with Terraform.

## What it does

Trains a logistic regression classifier on scikit-learn's breast cancer
dataset, tracks the run as a Prefect flow made up of discrete tasks, stores
the trained model and metrics in S3, and sends a Microsoft Teams alert if
any step fails.

The focus of this project isn't the ML itself (it's a standard textbook
dataset and model) — it's everything around it: orchestration, retries,
failure alerting, infrastructure as code, and running real workloads on
AWS rather than a laptop.

## Architecture

- **Pipeline code** (`src/pipeline.py`) — a Prefect flow with four tasks:
  load/preprocess data, train, evaluate, and save artifacts to S3.
- **Orchestration** — a self-hosted Prefect server running on AWS ECS
  Fargate, sitting behind an Application Load Balancer for a stable,
  non-changing URL.
- **Networking** — a dedicated VPC with public subnets (ALB, NAT Gateway)
  and private subnets (the Prefect server task itself has no direct public
  IP; all inbound traffic goes through the ALB).
- **Storage & secrets** — S3 for model artifacts, AWS Secrets Manager for
  the Teams webhook URL (fetched by the pipeline at runtime, never
  hardcoded).
- **Alerting** — a Prefect `on_failure` hook posts an Adaptive Card to a
  Microsoft Teams channel via a Workflows webhook.
- **Infrastructure as code** — everything above is provisioned with
  Terraform (`terraform/`).

## Status

- [x] Local ML pipeline (train/evaluate/save) wrapped in Prefect tasks and a flow
- [x] Retries and failure alerting via Microsoft Teams
- [x] S3 + Secrets Manager provisioned via Terraform
- [x] Custom VPC (public/private subnets, NAT Gateway) provisioned
- [x] Self-hosted Prefect server running on ECS Fargate
- [x] Application Load Balancer in front of the Prefect server (stable URL,
      server moved into private subnets)
- [ ] ECS work pool + containerized flow deployment
- [ ] Flow executed as a real ECS Fargate task (not just locally)

## Tech stack

Python, scikit-learn, Prefect 3.x, boto3, Terraform, AWS (S3, Secrets
Manager, ECS Fargate, ECR, Application Load Balancer, CloudWatch Logs),
Microsoft Teams Workflows webhooks.

## Running this yourself

1. Python environment: `pip install -r requirements.txt`
2. AWS credentials configured (`aws configure sso` or equivalent)
3. Copy `terraform/terraform.tfvars.example` to `terraform/terraform.tfvars`
   and fill in your own values (see that file for what each one means)
4. `cd terraform && terraform init && terraform apply`
5. `python3 src/pipeline.py`

## Part of a larger curriculum

This is project 1 of 7, each project in its own repo, building up from a
single orchestrated pipeline like this toward a fuller production-style
MLOps setup across the series.
