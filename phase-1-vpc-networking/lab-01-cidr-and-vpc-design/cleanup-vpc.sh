#!/usr/bin/env bash
set -euo pipefail

REGION="ap-south-1"
VPC_ID=$(aws ec2 describe-vpcs \
  --filters "Name=tag:Name,Values=lab01-prod-vpc" \
  --region "$REGION" \
  --query 'Vpcs[0].VpcId' --output text)

if [ "$VPC_ID" == "None" ] || [ -z "$VPC_ID" ]; then
  echo "No VPC found with Name=lab01-prod-vpc"
  exit 0
fi

echo "Deleting subnets in $VPC_ID..."
for SUBNET_ID in $(aws ec2 describe-subnets --filters "Name=vpc-id,Values=$VPC_ID" --region "$REGION" --query 'Subnets[*].SubnetId' --output text); do
  aws ec2 delete-subnet --subnet-id "$SUBNET_ID" --region "$REGION"
  echo "Deleted Subnet: $SUBNET_ID"
done

echo "Deleting VPC $VPC_ID..."
aws ec2 delete-vpc --vpc-id "$VPC_ID" --region "$REGION"
echo "Cleanup complete."
