# 06 · AWS with Terraform, part 1: foundations (7–9 h)

> **How this module works:** you do not click or type `aws` commands to build things. Every AWS resource in exercises 06 and 07 is written in **Terraform**, planned, applied, checked, and destroyed. You learn each AWS service *and* Infrastructure as Code at the same time, which is how real teams work and a strong CV line: "I built and tore down my AWS environment with Terraform."
>
> You write your code in `terraform/<stack>/` (see [terraform/README.md](../terraform/README.md)). Reference solutions are in `exercises/solutions/terraform/`. Try for 15–20 minutes before you look.

> ## ⚠️ Read this before you touch AWS
> - AWS charges real money. **Every task ends with `terraform destroy`. Do it the same day.**
> - **Free Tier changed on 15 July 2025.** Accounts opened after that date get the *Free plan*: up to US$200 in credits (US$100 at sign-up plus up to US$100 for completing starter activities), valid for up to 6 months. Some paid services cannot be used on the Free plan at all. Older accounts keep the legacy 12-month Free Tier (750 h/month of t2.micro or t3.micro, 5 GB S3, etc.). Check yours at **Billing → Free Tier** and read the current rules at https://aws.amazon.com/free/.
> - Things that cost money even when "idle": **NAT Gateways, Elastic IPs not attached to a running instance, Load Balancers, EKS clusters, and public IPv4 addresses** (about US$0.005/h each). This lab avoids them; if you add them, destroy them right away.
> - Never commit AWS keys, `terraform.tfvars` or `*.tfstate` to Git (the `.gitignore` already blocks them). If a key leaks, **deactivate it in IAM immediately**. Bots scan GitHub within minutes.
> - Use one region for everything (e.g. `us-east-1`) so nothing is forgotten in another region.

### 6.0 Account safety and tools (the only manual part)
Terraform needs credentials before it can build anything, so these steps are done by hand once.
1. Turn on **MFA for the root user**. After this, stop using root.
2. IAM → create a user `lab-admin` with **AdministratorAccess**, console access + MFA. Use it from now on.
3. Create an **access key** for `lab-admin`. Install the [AWS CLI v2](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html) and run `aws configure` (region `us-east-1`).
4. Install **Terraform** 1.11 or newer: https://developer.hashicorp.com/terraform/install (on WSL Ubuntu use the Linux apt instructions).
5. Check: `aws sts get-caller-identity` shows `lab-admin`, not root, and `terraform version` works.

*Better practice (stretch):* use IAM Identity Center and `aws configure sso` instead of long-lived access keys. Terraform picks up the SSO profile with `export AWS_PROFILE=<name>`.

### 6.1 Your first stack: budget alerts (`terraform/00-bootstrap`)
**Goal:** Before anything that can cost money, create cost alarms in code. This is your first Terraform project.
1. Create `terraform/00-bootstrap/` with:
   - `versions.tf`: a `terraform` block that requires the `hashicorp/aws` provider `~> 6.0`, and a `provider "aws"` block with `region = var.region` and `default_tags` (`Project = "devops-lab"`, `ManagedBy = "terraform"`).
   - `variables.tf`: `region` (default `us-east-1`) and `alert_email` (no default).
   - `main.tf`: two `aws_budgets_budget` resources:
     - **zero spend:** limit `0.01` USD monthly, email when ACTUAL > 100%.
     - **monthly:** limit `5` USD, email at 80% ACTUAL and 100% FORECASTED.
   - `terraform.tfvars` with your email (git-ignored).
2. Run the core workflow and read every line of the plan:
   ```bash
   cd terraform/00-bootstrap
   terraform init          # downloads the AWS provider into .terraform/
   terraform fmt && terraform validate
   terraform plan          # how many resources will be added?
   terraform apply
   ```
3. Open **Billing → Budgets** in the console and see your two budgets. You did not click to create them.
4. **Do not destroy this stack.** It protects you for the whole lab. You destroy it last (see 07, "Done when").

**Questions:** What is in `.terraform/` and `.terraform.lock.hcl`? Open `terraform.tfstate`: what does Terraform remember, and why must it never be committed? What would `terraform apply` do if you ran it again right now?

<details><summary>Hint</summary>

Provider docs for `aws_budgets_budget`: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/budgets_budget. Each alert is a `notification { ... }` block with `subscriber_email_addresses = [var.alert_email]`.
</details>

<details><summary>Solution</summary>

`exercises/solutions/terraform/00-bootstrap/` (`versions.tf`, `variables.tf`, the two budgets in `main.tf`). The state bucket in the same file belongs to 6.4, so leave it out for now.
</details>

### 6.2 S3 static website (`terraform/01-s3-website`)
**Goal:** Host a public web page on S3, built entirely in Terraform.
1. New folder; copy your `versions.tf` and the `region` variable.
2. Resources you need:
   - `aws_s3_bucket` with `bucket_prefix = "devops-lab-site-"` (unique name) and `force_destroy = true`.
   - `aws_s3_bucket_website_configuration` with `index.html` as the index document.
   - `aws_s3_bucket_public_access_block` that allows a public **policy** but still blocks ACLs.
   - `aws_s3_bucket_policy` that allows `s3:GetObject` on `<bucket-arn>/*` for everyone. Build the JSON with `data "aws_iam_policy_document"`.
   - `aws_s3_object` for `index.html` (`content_type = "text/html"`). Use `templatefile()` so the headline comes from a variable `message`.
   - An output `website_url`.
3. `terraform apply`, then open the URL.
4. Change `message` and run `plan`. Is it an update in place or a replacement? Apply and refresh the page.
5. **Cleanup:** `terraform destroy`.

**Questions:** Why does the bucket policy need `depends_on` the public access block? What happens on destroy without `force_destroy`?

<details><summary>Solution</summary>

`exercises/solutions/terraform/01-s3-website/`
</details>

### 6.3 IAM least privilege (`terraform/02-iam`)
**Goal:** A Jenkins user that can do exactly one thing: write build reports to one bucket.
1. Create a private reports bucket (`bucket_prefix = "devops-lab-reports-"`, all public access blocked).
2. Write a policy with `aws_iam_policy_document`: `s3:ListBucket` on the bucket ARN, `s3:PutObject` on `<bucket-arn>/*`. Nothing else.
3. Create `aws_iam_policy`, a group `devops-lab-ci` with the policy attached, a user `jenkins-deployer` in that group, and an `aws_iam_access_key` for the user.
4. Outputs: `reports_bucket`, `jenkins_access_key_id`, and `jenkins_secret_access_key` marked **`sensitive = true`**.
5. Apply, then prove least privilege with the new key:
   ```bash
   export AWS_ACCESS_KEY_ID=$(terraform output -raw jenkins_access_key_id)
   export AWS_SECRET_ACCESS_KEY=$(terraform output -raw jenkins_secret_access_key)
   echo test > r.txt && aws s3 cp r.txt s3://$(terraform output -raw reports_bucket)/   # works
   aws s3 ls                                   # AccessDenied: it can't list other buckets
   aws ec2 describe-instances                  # UnauthorizedOperation
   unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY
   ```
   New keys can take a few seconds to work. If the first command fails with `InvalidAccessKeyId`, wait 10 seconds and retry.
6. **Keep this stack** until you finish 7.5 (IAM is free and the bucket holds a few KB). Destroy it after.

**Questions:** Explain user vs group vs role vs policy. Why did we attach the policy to a group, not the user? Search `terraform.tfstate` for the secret key. What does that tell you about protecting state?

<details><summary>Solution</summary>

`exercises/solutions/terraform/02-iam/`
</details>

### 6.4 Remote state with locking
**Goal:** Move state off your laptop so Jenkins (7.5) and teammates can use it, with locking so two applies never run at once.
1. In `00-bootstrap`, add a state bucket: name `devops-lab-tfstate-<account-id>` (use `data "aws_caller_identity"`), **versioning on**, all public access blocked, and a lifecycle rule that expires old versions. Output its name. Apply.
2. In `02-iam`, add a `backend.tf` with an `s3` backend: your bucket, `key = "02-iam/terraform.tfstate"`, `encrypt = true`, `use_lockfile = true`.
3. Run `terraform init -migrate-state`, answer `yes`, then delete the local `terraform.tfstate*` files and check that `terraform plan` shows **no changes**.
4. Look in the bucket: you will see the state file, and a `.tflock` file appears while a plan runs.

**Questions:** Why can't the backend block use variables? Why does the bootstrap stack keep its own state locally (chicken and egg)? What does versioning give you if state gets corrupted?

<details><summary>Solution</summary>

State bucket: bottom of `exercises/solutions/terraform/00-bootstrap/main.tf`. Backend: `exercises/solutions/terraform/02-iam/backend.tf.example`. Use the same backend (with a different `key`) for `03-ec2-app` in exercise 07.
</details>

### 🧹 End-of-day cleanup check
1. `terraform destroy` in every stack you used today, except `00-bootstrap` (and `02-iam` if you are still working on 07).
2. Run `scripts/aws-cleanup-check.sh`. It lists running instances, volumes, Elastic IPs, load balancers, NAT gateways, buckets, and **every resource still tagged `Project=devops-lab`**. **It only reports. It deletes nothing.**

Next: [07 · AWS with Terraform, part 2](07-terraform.md).
