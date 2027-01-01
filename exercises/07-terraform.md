# 07 · AWS with Terraform, part 2: servers, monitoring, automation (8–10 h)

> Continues [06](06-aws.md). Same rules: you write every resource in Terraform, in `terraform/03-ec2-app/`, and you **`terraform destroy` the same day**. An EC2 instance left running is the most common surprise bill.
>
> Reference solution: `exercises/solutions/terraform/03-ec2-app/`. Each task has its own file there (`main.tf`, `iam.tf`, `monitoring.tf`, `ecr.tf`).

### 7.1 EC2: a Linux server in the cloud
**Goal:** Launch, secure and reach a server that runs the inventory-api. This is where your Linux skills pay off.
1. Create `terraform/03-ec2-app/` with `versions.tf`, and a `backend.tf` that uses your state bucket from 6.4 (`key = "03-ec2-app/terraform.tfstate"`).
2. Variables: `region`, `instance_type` (default `t3.micro`), `my_ip_cidr`, `public_key_path` (default `~/.ssh/id_ed25519.pub`), `github_repo_url`. Add `validation` blocks so `instance_type` must be a Free Tier size and `my_ip_cidr` must end in `/32`.
3. Resources:
   - `data "aws_ssm_parameter"` for the latest **Amazon Linux 2023** AMI (`/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64`).
   - `aws_key_pair` from your public key (create one with `ssh-keygen -t ed25519` if you have none).
   - `aws_security_group` plus `aws_vpc_security_group_ingress_rule` for **SSH (22) from `var.my_ip_cidr` only** and HTTP (80) from anywhere, and an egress rule for all traffic.
   - `aws_instance` with `credit_specification { cpu_credits = "standard" }`, an 8 GB gp3 root volume, and `user_data` from a template that installs Docker and git, clones your repo, builds the image and runs it on port 80 (`-p 80:8000`).
   - Outputs: `public_ip`, `health_url`, `ssh_command`.
4. Run it:
   ```bash
   cd terraform/03-ec2-app
   cp ../../exercises/solutions/terraform/03-ec2-app/terraform.tfvars.example terraform.tfvars   # then edit
   terraform init && terraform fmt -check && terraform validate
   terraform plan        # how many resources?
   terraform apply
   curl $(terraform output -raw health_url)   # give it 2–3 minutes to boot
   $(terraform output -raw ssh_command)       # look around: docker ps, journalctl, df -h
   ```
   If `/health` does not answer, SSH in and read `/var/log/cloud-init-output.log`.
5. **Cleanup** (if you stop here): `terraform destroy`, then `scripts/aws-cleanup-check.sh`.

**Questions:** Why is `aws_ssm_parameter` better than a hard-coded AMI ID? When does `user_data` run? Why is SSH limited to your IP? Why `cpu_credits = "standard"` on a t3? Try `terraform console` and type `aws_instance.app.public_ip`.

<details><summary>Solution</summary>

`exercises/solutions/terraform/03-ec2-app/main.tf`, `variables.tf`, `outputs.tf`, `user_data.sh.tftpl`. Leave out `iam_instance_profile` until 7.3.
</details>

### 7.2 Change something and read the plan
1. Add a tag `Owner = "<your name>"` to the instance. Run `plan`. Update in place or replacement?
2. Change `user_data` (e.g. run 2 gunicorn workers). Run `plan`. Why is this a replacement? (Hint: `user_data_replace_on_change`.)
3. Change your IP in `terraform.tfvars` (e.g. you moved to a café). Which single resource changes?
4. Delete the HTTP rule **in the console**, then run `plan`. Terraform spots the *drift* and puts it back on `apply`.

### 7.3 IAM role for the instance (no keys on servers)
**Goal:** The instance gets temporary credentials from a role, and you can open a shell without SSH.
1. In `iam.tf`: `aws_iam_role` with an assume-role policy for `ec2.amazonaws.com`, attach the AWS managed policy `AmazonSSMManagedInstanceCore`, and create an `aws_iam_instance_profile`.
2. Set `iam_instance_profile` on the instance. Run `plan`. Is it an update in place?
3. Apply, install the [Session Manager plugin](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-install-plugin.html), and connect with `aws ssm start-session --target $(terraform output -raw instance_id)`.
4. *Stretch:* remove the SSH rule and the key pair completely. You still get a shell. Why is that safer?

**Questions:** Why do EC2 instances use **roles** instead of access keys? On the instance, run `curl -s http://169.254.169.254/latest/meta-data/iam/info` (AL2023 needs an IMDSv2 token first; find out how). Where do the credentials come from and how long do they last?

<details><summary>Solution</summary>

`exercises/solutions/terraform/03-ec2-app/iam.tf`
</details>

### 7.4 CloudWatch alarm + SNS email
**Goal:** Get an email when CPU stays above 70% for 5 minutes.
1. In `monitoring.tf`: `aws_sns_topic`, `aws_sns_topic_subscription` (protocol `email`, endpoint `var.alert_email`), and `aws_cloudwatch_metric_alarm` on `AWS/EC2` `CPUUtilization` for your instance (`dimensions = { InstanceId = aws_instance.app.id }`), threshold 70, period 300, 1 evaluation period, alarm and OK actions to the topic.
2. Apply and **click the confirmation link** in the email from AWS.
3. On the instance: `yes > /dev/null &`. Watch the alarm go to `ALARM` (5–10 min), get the email, then `kill %1` and wait for `OK`.
4. **Cleanup:** `terraform destroy`.

**Questions:** Why does `terraform destroy` succeed even if you never confirmed the subscription? What does `treat_missing_data` do?

<details><summary>Solution</summary>

`exercises/solutions/terraform/03-ec2-app/monitoring.tf`
</details>

### 7.5 Jenkins → AWS
**Goal:** Your pipelines talk to AWS: one publishes a build report, one runs Terraform.
1. **Build report:** store the `jenkins-deployer` key from 6.3 (`terraform output` in `02-iam`) in Jenkins as an "AWS Credentials" item (plugin **AWS Credentials** / **Pipeline: AWS Steps**) or as two secret-text credentials. Add a stage that writes a small HTML report (build number, git commit, test count) and uploads it with `aws s3 cp` to the reports bucket, using the `amazon/aws-cli` image as the stage agent. Then try `aws s3 ls` in the stage and watch it fail: least privilege works.
2. **Infra pipeline:** create a pipeline `infra` for `terraform/03-ec2-app` with stages **fmt/validate → plan → input "Apply?" → apply**, using the `hashicorp/terraform` image as the agent. It needs broader permissions than `jenkins-deployer`, so store a separate credential (`aws-admin`, the `lab-admin` key) for it. Pass `tfvars` values as `TF_VAR_...` environment variables, not a committed file.
3. Add a separate **destroy** job with a confirmation `input`. Never run `apply -auto-approve` without a human check in this lab.

**Questions:** Why does the infra pipeline only work because of 6.4 (remote state)? What would happen with local state inside the Jenkins container? In real teams, how would you avoid storing long-lived admin keys in Jenkins (look up OIDC / IAM roles for CI)?

### 7.6 Stretch: ECR registry
1. In `ecr.tf`: `aws_ecr_repository` `inventory-api` (`image_tag_mutability = "IMMUTABLE"`, `scan_on_push = true`, `force_delete = true`) and an `aws_ecr_lifecycle_policy` that keeps only the 5 newest images. Output the repository URL.
2. Attach `AmazonEC2ContainerRegistryReadOnly` to the instance role from 7.3.
3. Push the image from your laptop (`aws ecr get-login-password | docker login ...`, `docker tag`, `docker push`), then on the instance pull and run it. No keys on the server: the role does it.
4. **Cleanup:** `terraform destroy` deletes the repository and its images.

### 7.7 Stretch: modules
Turn the security group + instance into a module in `terraform/modules/web-server` (inputs: `instance_type`, `my_ip_cidr`, `user_data`, `instance_profile`; outputs: `public_ip`, `instance_id`) and call it from `03-ec2-app/main.tf`. Run `plan`: Terraform wants to destroy and recreate because the resource addresses changed. Fix that with `moved { from = ... to = ... }` blocks so the plan shows **no changes**.

## ✅ Done when
- `terraform apply` in `03-ec2-app` gives you a working URL, alarm emails, and a shell through Session Manager.
- `terraform destroy` in `03-ec2-app`, `02-iam` and `01-s3-website` removes everything, and `scripts/aws-cleanup-check.sh` shows nothing tagged `Project=devops-lab` except the bootstrap budgets and state bucket.
- When you finish the whole lab (after the capstone), destroy `00-bootstrap` last.
