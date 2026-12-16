# 07 · Terraform: Infrastructure as Code (5–6 h)

> **Why this is in the lab:** in exercise 06 you clicked and typed commands to build infrastructure. Real teams describe it in code, review it in pull requests and recreate it with one command. Terraform is the most requested IaC tool in DevOps job ads, and "I built my AWS environment with Terraform" is a strong CV line.

Install Terraform: https://developer.hashicorp.com/terraform/install. Do exercise 6.0 first (AWS CLI configured, budget alerts on).

### 7.1 Read before you run
Open the files in `terraform/` and answer:
- What does `data "aws_ssm_parameter"` do, and why is it better than hard-coding an AMI ID?
- What is `user_data` and when does it run?
- Why is SSH limited to `var.my_ip_cidr`?

### 7.2 Plan, apply, verify, destroy
```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars   # fill in your IP and repo URL
terraform init
terraform fmt -check && terraform validate
terraform plan        # read it! how many resources will be created?
terraform apply
curl $(terraform output -raw health_url)       # give it 2–3 minutes to boot
terraform destroy     # ⚠️ always, the same day
```
If `/health` does not answer, SSH in and read `/var/log/cloud-init-output.log`.

### 7.3 Change something
1. Add a tag `Owner = "<your name>"` to the instance. Run `plan`. Is it an update in place or a replacement?
2. Change `user_data` (e.g. run 2 gunicorn workers). Run `plan`. Why is this a replacement?
3. Add an S3 bucket resource for build reports (use `bucket_prefix` so the name is unique) and output its name.

### 7.4 State
1. Look at `terraform.tfstate`. Why must it never be committed to Git? (Check `.gitignore`.)
2. *Stretch:* move the state to an S3 backend with `use_lockfile = true` (create the state bucket by hand first). Explain why teams use remote state.

### 7.5 Run Terraform from Jenkins
Create a pipeline `infra` with stages **fmt/validate → plan → input "Apply?" → apply**, using the `hashicorp/terraform` image as the agent and AWS credentials from Jenkins. Add a separate **destroy** job with a confirmation `input`. Never run `apply -auto-approve` without a human check in this lab.

### 7.6 Stretch: modules
Turn the security group + instance into a module in `terraform/modules/web-server` and call it from `main.tf`.

## ✅ Done when
`terraform apply` gives you a working URL and `terraform destroy` removes everything, and `scripts/aws-cleanup-check.sh` shows nothing left over.
