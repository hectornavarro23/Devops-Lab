# 09 · Capstone project (1–2 weekends)

Put everything together into one project you can demo in an interview.

## The brief
"Every push to `main` of the inventory API is linted, tested, built into a Docker image, pushed to a registry, and deployed to a server on AWS that was created with Terraform. A failed test or failed health check stops the release. The whole AWS environment can be destroyed and recreated with one command."

## Requirements
1. **Infrastructure:** Terraform creates the EC2 instance, security group, an ECR repository (or use Docker Hub), and an IAM role for the instance so it can pull images without access keys.
2. **Pipeline (Jenkinsfile):** checkout → lint → test (with coverage gate) → build → security scan (Trivy) → push image tagged with the git commit SHA → deploy to EC2 over SSH (`docker pull` + `docker run`) → smoke test against the public URL → notify.
3. **Rollback:** a parameter to redeploy any previous tag.
4. **Docs:** a README with an architecture diagram, how to run it, and a "what I'd do next" section.
5. **Cost:** a `make destroy` (or script) that tears everything down, and a note on what the project costs per day if left running.

## Optional upgrades
- Replace Jenkins with **GitHub Actions** in a second branch and write a short comparison (great interview topic).
- Add Prometheus + Grafana (in Docker Compose) to monitor the app.
- Deploy to the kind cluster from Jenkins instead of EC2.
- Ansible playbook to configure the server instead of `user_data`.

## ✅ Done when
You can record a 3–5 minute screen video: push a change → pipeline runs → new version is live on AWS → you roll it back. Then run your destroy script on camera.
