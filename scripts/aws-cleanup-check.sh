#!/usr/bin/env bash
# Lists AWS resources that commonly cause surprise bills. Read-only: it deletes NOTHING.
# Usage: scripts/aws-cleanup-check.sh [region]
set -uo pipefail
REGION="${1:-$(aws configure get region)}"
REGION="${REGION:-us-east-1}"
echo "== Checking region: $REGION =="
echo "-- Account: $(aws sts get-caller-identity --query Arn --output text)"

section() { echo; echo "## $1"; }

section "EC2 instances (not terminated)"
aws ec2 describe-instances --region "$REGION" \
  --filters Name=instance-state-name,Values=pending,running,stopping,stopped \
  --query 'Reservations[].Instances[].[InstanceId,InstanceType,State.Name,PublicIpAddress]' --output table

section "EBS volumes not attached to anything"
aws ec2 describe-volumes --region "$REGION" --filters Name=status,Values=available \
  --query 'Volumes[].[VolumeId,Size,CreateTime]' --output table

section "Elastic IPs (charged when idle)"
aws ec2 describe-addresses --region "$REGION" --query 'Addresses[].[PublicIp,InstanceId]' --output table

section "NAT gateways (expensive!)"
aws ec2 describe-nat-gateways --region "$REGION" --filter Name=state,Values=available,pending \
  --query 'NatGateways[].[NatGatewayId,State]' --output table

section "Load balancers"
aws elbv2 describe-load-balancers --region "$REGION" --query 'LoadBalancers[].[LoadBalancerName,Type]' --output table

section "EKS clusters"
aws eks list-clusters --region "$REGION" --output table

section "RDS databases"
aws rds describe-db-instances --region "$REGION" --query 'DBInstances[].[DBInstanceIdentifier,DBInstanceClass,DBInstanceStatus]' --output table

section "S3 buckets (all regions)"
aws s3 ls

echo
echo "If anything above is not something you are using right now, delete it."
echo "Also check Billing -> Bills and Billing -> Free Tier in the console."
