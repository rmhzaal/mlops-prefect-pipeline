# MLOps Prefect Pipeline

Project 1 of a 7-project MLOps curriculum: a small machine learning
pipeline, orchestrated with [Prefect](https://www.prefect.io/), deployed on
AWS infrastructure built with Terraform.

## What it does

Trains a logistic regression classifier on scikit-learn's breast cancer
dataset, tracks the run as a Prefect flow made up of discrete tasks, stores
the trained model and metrics in S3, and sends a Microsoft Teams alert if
any step fails.

The focus of this project isn't the ML itself (it's a standard textbook
dataset and model) — it's everything around it: orchestration, retries,
failure alerting, infrastructure as code, and actually running the flow as
a real containerized workload on AWS rather than on a offline local laptop.

## Architecture

- **Pipeline code** (`src/pipeline.py`) — a Prefect flow with four tasks:
  load/preprocess data, train, evaluate, and save artifacts to S3.
- **Orchestration** — a self-hosted Prefect server running on AWS ECS
  Fargate.
- **Two load balancers, deliberately** — a public Application Load Balancer
  gives the Prefect UI and the local CLI/worker a stable address from
  outside the VPC. A second, internal-only ALB exists purely so flow run
  tasks (which execute *inside* the VPC) can report their own state back
  to the server without routing out through the NAT Gateway and back in
  again, a same-VPC "hairpin" pattern that reliably hangs rather than
  fails cleanly.
- **Networking** — a dedicated VPC with public subnets (both ALBs, NAT
  Gateway) and private subnets (the Prefect server and every flow run
  task, neither has a direct public IP).
- **Storage & secrets** — S3 for model artifacts, AWS Secrets Manager for
  the Teams webhook URL (fetched by the pipeline at runtime, never
  hardcoded).
- **Containerized flow execution** — the flow's own code and dependencies
  are packaged into a Docker image, pushed to a dedicated ECR repository,
  and run as on-demand ECS Fargate tasks via a Prefect ECS work pool and
  worker, each with a narrowly-scoped IAM task role (S3 and Secrets
  Manager access only, nothing more).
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
- [x] Application Load Balancer in front of the Prefect server (stable URL, server moved into private subnets)
- [x] ECS work pool + containerized flow deployment
- [x] Flow executed as a real ECS Fargate task, verified end to end

## Proof it works

Work pool created, both from the CLI and reflected in the Prefect UI:

![Work pool created via CLI](docs/screenshots/01-work-pool-created-cli.png)
![Work pool shown in the Prefect UI](docs/screenshots/02-work-pool-created-ui.png)

Worker started and polling the pool for runs:

![Worker started](docs/screenshots/03-worker-started.png)

A flow run triggered and submitted to ECS:

![Deployment run triggered](docs/screenshots/04-deployment-run-triggered.png)

The complete execution chain, running as a real ECS Fargate task rather
than locally, all four tasks finishing `Completed()`, real evaluation
metrics, and the artifacts landing in S3:

![Full execution chain completed](docs/screenshots/05-execution-chain-completed.png)

The same run shown in the Prefect UI's own graph view, all four tasks
completed in under two seconds:

![Flow run graph in the Prefect UI](docs/screenshots/07-flow-run-graph-ui.png)

Failure alerting verified end to end with a deliberate induced failure:

![Teams failure alert](docs/screenshots/06-teams-failure-alert.png)

## A few real issues hit and fixed along the way

- A Microsoft Defender ATP false positive that looked identical to an AWS
  networking failure, root-caused by direct evidence (CloudWatch logs,
  `curl`) rather than assumption.
- The Prefect UI's classic default of calling back to `127.0.0.1`,
  permanently fixed with a stable load balancer address instead of a
  Fargate task's public IP that changes on every redeploy.
- A same-VPC ALB "hairpin" routing bug: flow run tasks inside the VPC
  couldn't reach the server through the public-facing ALB at all,
  confirmed with a raw TCP connection test from inside a disposable ECS
  Exec session, fixed with a dedicated internal load balancer.
- A missing `logs:CreateLogGroup` IAM permission that only ever mattered
  once something other than a pre-existing, Terraform-created log group
  needed one created on the fly.

## Tech stack

Python, scikit-learn, Prefect 3.x, boto3, Docker, Terraform, AWS (S3,
Secrets Manager, ECS Fargate, ECR, Application Load Balancer, CloudWatch
Logs), Microsoft Teams Workflows webhooks.

## Running this yourself

1. Python environment: `pip install -r requirements.txt`
2. AWS credentials configured (`aws configure sso` or equivalent)
3. Copy `terraform/terraform.tfvars.example` to `terraform/terraform.tfvars`
   and fill in your own values (see that file for what each one means)
4. `cd terraform && terraform init && terraform apply`
5. `python3 src/pipeline.py` (locally), or `python3 src/deploy_ecs.py`
   followed by `prefect worker start --pool mlops-ecs-pool` and
   `prefect deployment run 'ml-pipeline/ecs-deployment'` (on ECS Fargate)

## Part of a larger curriculum

This is project 1 of 7, each project in its own repo, building up from a
single orchestrated pipeline like this toward a fuller production-style
MLOps setup across the series.
