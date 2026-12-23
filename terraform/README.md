# terraform/ — your AWS infrastructure, written by you

In exercises 06 and 07 you build every AWS resource with Terraform instead of the console or CLI.
You write the code here, one folder ("stack") per task. Each stack has its own state, so you can
create and destroy it on its own.

| Folder (you create it) | Exercise | What it builds | Lifetime |
|---|---|---|---|
| `00-bootstrap/` | 6.1, 6.4 | Budgets with email alerts, S3 bucket for remote state | Whole lab. Destroy last. |
| `01-s3-website/` | 6.2 | Public static website on S3 | Destroy the same day |
| `02-iam/` | 6.3 | Reports bucket + least-privilege `jenkins-deployer` user | Until you finish 7.5 |
| `03-ec2-app/` | 7.1–7.6 | EC2 + security group + IAM role + CloudWatch alarm + ECR | ⚠️ Destroy the same day |

Reference solutions: `exercises/solutions/terraform/<same folder name>/`. Try first, compare after.

Every stack starts with the same `versions.tf` (provider + default tags). Type it yourself the
first time in 6.1, then copy it into each new folder.

Daily routine for any stack:
```bash
terraform fmt && terraform validate
terraform plan        # read it before you apply
terraform apply
terraform destroy     # same day for anything that costs money
```
