# Turning this lab into CV material

Finishing exercises is not enough. Recruiters and hiring managers need to *see* the work in under a minute. Here is how to present it.

## 1. Make the GitHub repo your showcase
- **Pin** the `devops-lab` repo (and the capstone repo, if separate) on your GitHub profile.
- Rewrite the top of `README.md` for a visitor, not a student:
  - One sentence on what it is ("A Jenkins CI/CD pipeline that tests, builds and deploys a containerised API to AWS, with infrastructure in Terraform").
  - An **architecture diagram** (draw.io / Excalidraw, exported as PNG into `docs/`).
  - **Screenshots**: Jenkins Stage View, a failing build blocked by tests, the app responding on AWS, `terraform plan` output.
  - "How to run it" in 3 commands.
  - "What I learned" and "What I'd do next".
- Keep commits small and meaningful. Reviewers read commit history.
- Add a GitHub profile README (a repo named after your username) with a short intro and links.

## 2. CV bullet points (pick the ones you actually did)
Write them as *action + tool + result*. Numbers help.

- Built a CI/CD pipeline in **Jenkins (declarative Jenkinsfile)** that lints, tests, builds and deploys a containerised Python API on every push, blocking releases on failed tests or health checks.
- Containerised a REST API with **Docker** (non-root, slim base image, health check), cutting image size by ~X% versus the default base image.
- Provisioned AWS infrastructure (**EC2, S3, IAM, Security Groups, CloudWatch**) with **Terraform**, enabling full environment create/destroy in under N minutes.
- Applied least-privilege **IAM** policies and Jenkins credentials management so no secrets are stored in code.
- Ran Jenkins with **Configuration as Code (JCasC)** in Docker Compose for a reproducible CI server.
- Deployed the service to **Kubernetes** (kind) with readiness/liveness probes, rolling updates and rollbacks.
- Automated Linux administration tasks with **Bash** (log analysis, health checks, cron jobs, user/permission management).

**Skills section example:**
`Linux (Ubuntu, Amazon Linux) · Bash · Git/GitHub · Jenkins · CI/CD · Docker · Docker Compose · AWS (EC2, S3, IAM, CloudWatch, ECR) · Terraform · Kubernetes (basics) · Python`

Label it honestly as a **"Projects"** entry (e.g. "DevOps CI/CD Lab, personal project") rather than work experience.

## 3. LinkedIn
- Add the project under **Projects** with the GitHub link and one screenshot.
- Post a short write-up when you finish the capstone: the problem, a diagram, one thing that broke and how you fixed it. Stories about debugging get far more attention than "I finished a course".
- Add the skills above to your Skills section.

## 4. Certifications that pair well (optional)
| Cert | Why | Effort |
|---|---|---|
| **AWS Certified Cloud Practitioner** | Entry-level, quick win, shows AWS basics | 2–4 weeks |
| **AWS Certified Solutions Architect – Associate** | The most recognised AWS cert for DevOps/cloud roles | 1–3 months |
| **HashiCorp Terraform Associate** | Matches exercises 06–07 | 2–4 weeks |
| **Linux Foundation LFCS** or **CKA** | Linux admin / Kubernetes, hands-on exams | 1–3 months |

Check current prices and exam versions on each vendor's website. They change.

## 5. Interview prep: be ready to explain
- Walk through your pipeline stage by stage and why each stage exists.
- What happens when a test fails? How do you roll back?
- How do you keep secrets out of Git? (Jenkins credentials, IAM roles, `.gitignore`.)
- Image vs container; why slim images; why run as non-root.
- Why Terraform state matters and why teams use remote state with locking.
- A Linux troubleshooting story: "the disk was full / the script would not run, and here is how I found out why" (exercises 1.3 and 1.4).
- What you would improve with more time (monitoring, blue/green deploys, GitHub Actions, EKS).
