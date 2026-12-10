#!/usr/bin/env bash
set -euo pipefail

REGION="ap-south-1"
VPC_ID=$(aws ec2 describe-vpcs --filters "Name=tag:Name,Values=lab03-sec-vpc" --region "$REGION" --query 'Vpcs[0].VpcId' --output text)

if [ "$VPC_ID" == "None" ] || [ -z "$VPC_ID" ]; then
  echo "No lab03-sec-vpc found."
  exit 0
fi

echo "1. Re-associating Private Subnet to Default NACL & Deleting Custom NACL..."
DEFAULT_NACL=$(aws ec2 describe-network-acls --filters "Name=vpc-id,Values=$VPC_ID" "Name=default,Values=true" --region "$REGION" --query 'NetworkAcls[0].NetworkAclId' --output text)
CUSTOM_NACL=$(aws ec2 describe-network-acls --filters "Name=tag:Name,Values=lab03-private-nacl" --region "$REGION" --query 'NetworkAcls[0].NetworkAclId' --output text)

if [ "$CUSTOM_NACL" != "None" ] && [ -n "$CUSTOM_NACL" ]; then
  ASSOC_ID=$(aws ec2 describe-network-acls --network-acl-ids "$CUSTOM_NACL" --region "$REGION" --query 'NetworkAcls[0].Associations[0].NetworkAclAssociationId' --output text)
  if [ "$ASSOC_ID" != "None" ] && [ -n "$ASSOC_ID" ]; then
    aws ec2 replace-network-acl-association --association-id "$ASSOC_ID" --network-acl-id "$DEFAULT_NACL" --region "$REGION" >/dev/null
  fi
  aws ec2 delete-network-acl --network-acl-id "$CUSTOM_NACL" --region "$REGION"
  echo "Deleted Custom NACL: $CUSTOM_NACL"
fi

echo "2. Deleting Custom Security Groups..."
for SG_NAME in lab03-app-sg lab03-web-sg; do
  SG_ID=$(aws ec2 describe-security-groups --filters "Name=vpc-id,Values=$VPC_ID" "Name=group-name,Values=$SG_NAME" --region "$REGION" --query 'SecurityGroups[0].GroupId' --output text)
  if [ "$SG_ID" != "None" ] && [ -n "$SG_ID" ]; then
    aws ec2 delete-security-group --group-id "$SG_ID" --region "$REGION"
    echo "Deleted Security Group: $SG_NAME ($SG_ID)"
  fi
done

echo "3. Deleting Subnets & VPC..."
for SUB_ID in $(aws ec2 describe-subnets --filters "Name=vpc-id,Values=$VPC_ID" --region "$REGION" --query 'Subnets[*].SubnetId' --output text); do
  aws ec2 delete-subnet --subnet-id "$SUB_ID" --region "$REGION"
done
aws ec2 delete-vpc --vpc-id "$VPC_ID" --region "$REGION"
echo "Lab 03 cleanup complete."
