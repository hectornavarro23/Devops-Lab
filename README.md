# DevOps Practice Lab: Linux · Git · Docker · Jenkins CI/CD · AWS · Terraform · Kubernetes

A self-paced, hands-on lab to build job-ready DevOps skills. Everything except the AWS exercises runs on your own computer for free.

## What's inside
```
devops-lab/
├── docker-compose.yml      # Jenkins + Docker-in-Docker + an Ubuntu practice server
├── jenkins/                # Jenkins image: plugins + Configuration as Code
├── linux-box/              # Ubuntu box with SSH and pre-built Linux challenges
├── app/                    # Sample Python REST API, tests, Dockerfile
├── Jenkinsfile             # Starter pipeline (you extend it in exercise 05)
├── terraform/              # Your AWS infrastructure as code, one folder per stack (exercises 06–07)
├── k8s/                    # Kubernetes manifests (exercise 08)
├── scripts/                # aws-cleanup-check.sh (read-only cost check)
├── exercises/              # 00–09, each with goals, hints and solutions
└── PORTFOLIO.md            # How to turn this into CV / LinkedIn material
```

## Quick start
```bash
docker compose up -d --build
```
- Jenkins: http://localhost:8080 (admin / admin123)
- Linux box: `ssh -p 2222 student@localhost` (student / student)

Then start with [exercises/00-setup.md](exercises/00-setup.md).

## Learning path
| # | Module | Time | Cost |
|---|---|---|---|
| 00 | [Setup](exercises/00-setup.md) | 30 min | Free |
| 01 | [Linux fundamentals](exercises/01-linux.md) | 6–10 h | Free |
| 02 | [Git & GitHub](exercises/02-git-github.md) ⭐ | 3–4 h | Free |
| 03 | [Docker](exercises/03-docker.md) ⭐ | 5–6 h | Free |
| 04 | [Jenkins basics](exercises/04-jenkins-basics.md) | 4–5 h | Free |
| 05 | [CI/CD pipeline](exercises/05-cicd-pipeline.md) | 6–8 h | Free |
| 06 | [AWS with Terraform 1: budgets, S3, IAM, remote state](exercises/06-aws.md) ⭐ | 7–9 h | Free Tier / credits ⚠️ |
| 07 | [AWS with Terraform 2: EC2, IAM roles, CloudWatch, Jenkins, ECR](exercises/07-terraform.md) ⭐ | 8–10 h | Free Tier / credits ⚠️ |
| 08 | [Kubernetes basics](exercises/08-kubernetes.md) ⭐ | 5–6 h | Free (local) |
| 09 | [Capstone project](exercises/09-capstone.md) | 1–2 weekends | Free Tier / credits ⚠️ |

At 6–8 hours a week this is roughly 2–3 months.

⭐ = **recommended additions** beyond what you asked for:
- **Git & GitHub:** every pipeline starts from a repo, and your GitHub profile *is* your portfolio.
- **Docker:** appears in most DevOps job ads, and it is how modern Jenkins pipelines build and ship software.
- **Terraform:** every AWS task in 06–07 is built with Terraform, never by clicking, so you learn AWS and Infrastructure as Code together. It is one of the most requested DevOps skills.
- **Kubernetes basics:** often listed in DevOps roles. Done locally with kind, so it costs nothing.

## ⚠️ AWS cost safety
AWS exercises are designed to stay within the Free Tier / free credits, **but only if you clean up**. Create the budget alerts in exercise 6.1 before anything else, finish every AWS session with `terraform destroy`, and run `scripts/aws-cleanup-check.sh` to see what is still running.

## How to use the exercises
Each task has a **Goal**, a **Hint** and a **Solution** (collapsed). Try for at least 15–20 minutes before opening a hint. Write down what broke and how you fixed it. Those notes become your interview stories (see [PORTFOLIO.md](PORTFOLIO.md)).

## Stopping and resetting
```bash
docker compose stop        # pause (keeps everything)
docker compose down        # remove containers, keep Jenkins data
docker compose down -v     # full reset
```

## Security note
This lab uses default passwords and a privileged Docker-in-Docker container for convenience. That is fine on your own laptop. Never expose these ports to the internet as-is.
