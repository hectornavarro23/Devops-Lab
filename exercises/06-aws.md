# 06 · AWS (8–10 h)

> ## ⚠️ Read this before you touch AWS
> - AWS charges real money. **Every task ends with a cleanup step. Do it the same day.**
> - **Free Tier changed on 15 July 2025.** Accounts opened after that date get the *Free plan*: up to US$200 in credits (US$100 at sign-up plus up to US$100 for completing starter activities), valid for up to 6 months. Some paid services cannot be used on the Free plan at all. Older accounts keep the legacy 12-month Free Tier (750 h/month of t2.micro or t3.micro, 5 GB S3, etc.). Check yours at **Billing → Free Tier** and read the current rules at https://aws.amazon.com/free/.
> - Things that cost money even when "idle": **NAT Gateways, Elastic IPs not attached to a running instance, Load Balancers, EKS clusters, and public IPv4 addresses** (about US$0.005/h each). This lab avoids them; if you add them, delete them right away.
> - Never commit AWS keys to Git. If you do by accident, **deactivate the key in IAM immediately**. Bots scan GitHub within minutes.
> - Use one region for everything (e.g. `us-east-1`) so nothing is forgotten in another region.

### 6.0 Account safety first (do not skip)
1. Turn on **MFA for the root user**. After this, stop using root.
2. **Billing → Budgets → Create budget → "Zero spend budget"** (emails you as soon as you spend 1 cent) and a monthly budget of US$5.
3. IAM → create a user `lab-admin` with **AdministratorAccess**, console access + MFA. Use it from now on.
4. Create an **access key** for `lab-admin` (CLI use). Install the [AWS CLI v2](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html) and run `aws configure`.
5. Check: `aws sts get-caller-identity` shows `lab-admin`, not root.

*Better practice (stretch):* use IAM Identity Center and `aws configure sso` instead of long-lived access keys.

### 6.1 S3: static website
**Goal:** Host a page on S3 from the CLI.
1. Create a bucket with a globally unique name, e.g. `<yourname>-devops-lab-site`.
2. Upload an `index.html`, enable static website hosting, and allow public read on that bucket only.
3. Open the website endpoint in a browser.
4. **Cleanup:** `aws s3 rb s3://<bucket> --force`

<details><summary>Solution</summary>

```bash
B=<yourname>-devops-lab-site; R=us-east-1
aws s3 mb s3://$B --region $R
echo '<h1>Hello from my DevOps lab</h1>' > index.html
aws s3 cp index.html s3://$B/
aws s3 website s3://$B --index-document index.html
aws s3api put-public-access-block --bucket $B --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=false,RestrictPublicBuckets=false
aws s3api put-bucket-policy --bucket $B --policy "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Principal\":\"*\",\"Action\":\"s3:GetObject\",\"Resource\":\"arn:aws:s3:::$B/*\"}]}"
echo "http://$B.s3-website-$R.amazonaws.com"
# cleanup
aws s3 rb s3://$B --force
```
</details>

### 6.2 EC2: a Linux server in the cloud
**Goal:** Launch, secure and connect to a server. This is where your Linux skills pay off.
1. Create a key pair `lab-key` and save the `.pem` file (`chmod 400`).
2. Create a security group allowing **SSH (22) only from your IP** (`curl -s https://checkip.amazonaws.com`) and HTTP (80) from anywhere.
3. Launch **one `t3.micro`** (or `t2.micro` if your region shows that as Free Tier eligible) with the latest **Amazon Linux 2023** AMI.
4. SSH in, install Docker, and run the `inventory-api` image (build it on the instance from your GitHub repo) on port 80.
5. Open `http://<public-ip>/health`.
6. **Cleanup:** terminate the instance, delete the security group and key pair. Check that no volumes or Elastic IPs remain.

<details><summary>Solution</summary>

```bash
aws ec2 create-key-pair --key-name lab-key --query KeyMaterial --output text > lab-key.pem && chmod 400 lab-key.pem
MYIP=$(curl -s https://checkip.amazonaws.com)
SG=$(aws ec2 create-security-group --group-name lab-sg --description "lab" --query GroupId --output text)
aws ec2 authorize-security-group-ingress --group-id $SG --protocol tcp --port 22 --cidr $MYIP/32
aws ec2 authorize-security-group-ingress --group-id $SG --protocol tcp --port 80 --cidr 0.0.0.0/0
AMI=$(aws ssm get-parameter --name /aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64 --query Parameter.Value --output text)
ID=$(aws ec2 run-instances --image-id $AMI --instance-type t3.micro --key-name lab-key --security-group-ids $SG \
     --tag-specifications 'ResourceType=instance,Tags=[{Key=Project,Value=devops-lab}]' --query 'Instances[0].InstanceId' --output text)
aws ec2 wait instance-running --instance-ids $ID
IP=$(aws ec2 describe-instances --instance-ids $ID --query 'Reservations[0].Instances[0].PublicIpAddress' --output text)
ssh -i lab-key.pem ec2-user@$IP
# on the instance:
sudo dnf install -y docker git && sudo systemctl enable --now docker
git clone https://github.com/<you>/devops-lab.git && cd devops-lab
sudo docker build -t inventory-api app/ && sudo docker run -d -p 80:8000 --restart always inventory-api
exit
# cleanup
aws ec2 terminate-instances --instance-ids $ID && aws ec2 wait instance-terminated --instance-ids $ID
aws ec2 delete-security-group --group-id $SG
aws ec2 delete-key-pair --key-name lab-key && rm lab-key.pem
```
</details>

### 6.3 IAM: least privilege
1. Create an IAM **policy** that only allows `s3:PutObject` and `s3:ListBucket` on one bucket.
2. Create a user `jenkins-deployer` with only that policy.
3. Explain the difference between a user, a group, a role and a policy. Why do EC2 instances use **roles** instead of access keys?

### 6.4 CloudWatch
1. Create an alarm on your EC2 instance: CPU > 70% for 5 minutes → email you via SNS.
2. Generate load (`yes > /dev/null &` on the instance) and watch the alarm fire. Kill the process.
3. **Cleanup:** delete the alarm and SNS topic (and the instance, if it is still running).

### 6.5 Jenkins → AWS
**Goal:** Your pipeline publishes something to AWS.
1. Store the `jenkins-deployer` access key in Jenkins as an "AWS Credentials" item (install the **AWS Credentials** / **Pipeline: AWS Steps** plugin) or as two secret-text credentials.
2. Add a stage that builds a small HTML build report (build number, git commit, test count) and uploads it to your S3 bucket with `aws s3 cp` (use the `amazon/aws-cli` image as the stage agent).
3. *Stretch:* push the Docker image to **Amazon ECR** and run it on your EC2 instance. Watch costs: ECR storage is small but not always free; delete the repository after.

### 🧹 End-of-day cleanup check
Run `scripts/aws-cleanup-check.sh` from the lab folder. It lists running instances, unattached volumes, Elastic IPs, load balancers, NAT gateways and lab-tagged buckets in your region. **It only reports. It deletes nothing.**
