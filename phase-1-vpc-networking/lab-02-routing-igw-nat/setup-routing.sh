#!/usr/bin/env bash
set -euo pipefail

REGION="ap-south-1"
AZ="ap-south-1a"

echo "1. Creating VPC & Subnets..."
VPC_ID=$(aws ec2 create-vpc --cidr-block 10.0.0.0/16 --region "$REGION" \
  --tag-specifications 'ResourceType=vpc,Tags=[{Key=Name,Value=lab02-routing-vpc}]' \
  --query 'Vpc.VpcId' --output text)

PUB_SUBNET=$(aws ec2 create-subnet --vpc-id "$VPC_ID" --cidr-block 10.0.1.0/24 --availability-zone "$AZ" --region "$REGION" \
  --tag-specifications 'ResourceType=subnet,Tags=[{Key=Name,Value=lab02-public-az1}]' \
  --query 'Subnet.SubnetId' --output text)

PRIV_SUBNET=$(aws ec2 create-subnet --vpc-id "$VPC_ID" --cidr-block 10.0.11.0/24 --availability-zone "$AZ" --region "$REGION" \
  --tag-specifications 'ResourceType=subnet,Tags=[{Key=Name,Value=lab02-private-az1}]' \
  --query 'Subnet.SubnetId' --output text)

echo "2. Creating & Attaching Internet Gateway..."
IGW_ID=$(aws ec2 create-internet-gateway --region "$REGION" \
  --tag-specifications 'ResourceType=internet-gateway,Tags=[{Key=Name,Value=lab02-igw}]' \
  --query 'InternetGateway.InternetGatewayId' --output text)
aws ec2 attach-internet-gateway --vpc-id "$VPC_ID" --internet-gateway-id "$IGW_ID" --region "$REGION"

echo "3. Allocating Elastic IP & Creating NAT Gateway (takes ~60-90 seconds)..."
EIP_ALLOC=$(aws ec2 allocate-address --domain vpc --region "$REGION" \
  --tag-specifications 'ResourceType=elastic-ip,Tags=[{Key=Name,Value=lab02-nat-eip}]' \
  --query 'AllocationId' --output text)

NAT_ID=$(aws ec2 create-nat-gateway --subnet-id "$PUB_SUBNET" --allocation-id "$EIP_ALLOC" --region "$REGION" \
  --tag-specifications 'ResourceType=natgateway,Tags=[{Key=Name,Value=lab02-nat-gw}]' \
  --query 'NatGateway.NatGatewayId' --output text)

echo "Waiting for NAT Gateway $NAT_ID to become available..."
aws ec2 wait nat-gateway-available --nat-gateway-ids "$NAT_ID" --region "$REGION"

echo "4. Configuring Public Route Table -> IGW..."
PUB_RT=$(aws ec2 create-route-table --vpc-id "$VPC_ID" --region "$REGION" \
  --tag-specifications 'ResourceType=route-table,Tags=[{Key=Name,Value=lab02-public-rt}]' \
  --query 'RouteTable.RouteTableId' --output text)
aws ec2 create-route --route-table-id "$PUB_RT" --destination-cidr-block 0.0.0.0/0 --gateway-id "$IGW_ID" --region "$REGION" >/dev/null
aws ec2 associate-route-table --route-table-id "$PUB_RT" --subnet-id "$PUB_SUBNET" --region "$REGION" >/dev/null

echo "5. Configuring Private Route Table -> NAT Gateway..."
PRIV_RT=$(aws ec2 create-route-table --vpc-id "$VPC_ID" --region "$REGION" \
  --tag-specifications 'ResourceType=route-table,Tags=[{Key=Name,Value=lab02-private-rt}]' \
  --query 'RouteTable.RouteTableId' --output text)
aws ec2 create-route --route-table-id "$PRIV_RT" --destination-cidr-block 0.0.0.0/0 --nat-gateway-id "$NAT_ID" --region "$REGION" >/dev/null
aws ec2 associate-route-table --route-table-id "$PRIV_RT" --subnet-id "$PRIV_SUBNET" --region "$REGION" >/dev/null

echo "--- Verification: Route Tables & Active Routes ---"
aws ec2 describe-route-tables --filters "Name=vpc-id,Values=$VPC_ID" --region "$REGION" \
  --query 'RouteTables[*].{Name:Tags[?Key==`Name`]|[0].Value,RouteTableId:RouteTableId,Routes:Routes[*].{Dest:DestinationCidrBlock,Target:GatewayId||NatGatewayId}}' \
  --output json
