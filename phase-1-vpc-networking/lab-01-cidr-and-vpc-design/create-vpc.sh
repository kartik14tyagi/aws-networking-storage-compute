#!/usr/bin/env bash
set -euo pipefail

REGION="ap-south-1"
VPC_CIDR="10.0.0.0/16"
PUB_SUBNET_CIDR="10.0.1.0/24"
PRIV_SUBNET_CIDR="10.0.11.0/24"
AZ="ap-south-1a"

echo "1. Creating VPC..."
VPC_ID=$(aws ec2 create-vpc \
  --cidr-block "$VPC_CIDR" \
  --region "$REGION" \
  --tag-specifications 'ResourceType=vpc,Tags=[{Key=Name,Value=lab01-prod-vpc},{Key=Project,Value=AWS-Portfolio}]' \
  --query 'Vpc.VpcId' --output text)
echo "Created VPC: $VPC_ID"

echo "2. Enabling DNS Hostnames..."
aws ec2 modify-vpc-attribute --vpc-id "$VPC_ID" --enable-dns-hostnames '{"Value":true}' --region "$REGION"

echo "3. Creating Public Subnet ($PUB_SUBNET_CIDR)..."
PUB_SUBNET_ID=$(aws ec2 create-subnet \
  --vpc-id "$VPC_ID" \
  --cidr-block "$PUB_SUBNET_CIDR" \
  --availability-zone "$AZ" \
  --region "$REGION" \
  --tag-specifications 'ResourceType=subnet,Tags=[{Key=Name,Value=lab01-public-az1}]' \
  --query 'Subnet.SubnetId' --output text)
echo "Created Public Subnet: $PUB_SUBNET_ID"

echo "4. Creating Private Subnet ($PRIV_SUBNET_CIDR)..."
PRIV_SUBNET_ID=$(aws ec2 create-subnet \
  --vpc-id "$VPC_ID" \
  --cidr-block "$PRIV_SUBNET_CIDR" \
  --availability-zone "$AZ" \
  --region "$REGION" \
  --tag-specifications 'ResourceType=subnet,Tags=[{Key=Name,Value=lab01-private-app-az1}]' \
  --query 'Subnet.SubnetId' --output text)
echo "Created Private Subnet: $PRIV_SUBNET_ID"

echo "--- Verification Summary ---"
aws ec2 describe-subnets \
  --filters "Name=vpc-id,Values=$VPC_ID" \
  --region "$REGION" \
  --query 'Subnets[*].{Name:Tags[?Key==`Name`]|[0].Value,SubnetId:SubnetId,CIDR:CidrBlock,AvailableIPs:AvailableIpAddressCount,AZ:AvailabilityZone}' \
  --output table
