#!/usr/bin/env bash
set -euo pipefail

REGION="ap-south-1"
AZ="ap-south-1a"

echo "1. Creating VPC & Subnets..."
VPC_ID=$(aws ec2 create-vpc --cidr-block 10.0.0.0/16 --region "$REGION" \
  --tag-specifications 'ResourceType=vpc,Tags=[{Key=Name,Value=lab03-sec-vpc}]' \
  --query 'Vpc.VpcId' --output text)

PUB_SUBNET=$(aws ec2 create-subnet --vpc-id "$VPC_ID" --cidr-block 10.0.1.0/24 --availability-zone "$AZ" --region "$REGION" \
  --tag-specifications 'ResourceType=subnet,Tags=[{Key=Name,Value=lab03-public-az1}]' \
  --query 'Subnet.SubnetId' --output text)

PRIV_SUBNET=$(aws ec2 create-subnet --vpc-id "$VPC_ID" --cidr-block 10.0.11.0/24 --availability-zone "$AZ" --region "$REGION" \
  --tag-specifications 'ResourceType=subnet,Tags=[{Key=Name,Value=lab03-private-az1}]' \
  --query 'Subnet.SubnetId' --output text)

echo "2. Creating Chained Security Groups (Web Tier -> App Tier)..."
WEB_SG=$(aws ec2 create-security-group --group-name lab03-web-sg --description "Public Web/ALB Tier" --vpc-id "$VPC_ID" --region "$REGION" \
  --tag-specifications 'ResourceType=security-group,Tags=[{Key=Name,Value=lab03-web-sg}]' \
  --query 'GroupId' --output text)

APP_SG=$(aws ec2 create-security-group --group-name lab03-app-sg --description "Private Backend App Tier" --vpc-id "$VPC_ID" --region "$REGION" \
  --tag-specifications 'ResourceType=security-group,Tags=[{Key=Name,Value=lab03-app-sg}]' \
  --query 'GroupId' --output text)

# Web SG: Allow HTTP (80) from Internet
aws ec2 authorize-security-group-ingress --group-id "$WEB_SG" --protocol tcp --port 80 --cidr 0.0.0.0/0 --region "$REGION" >/dev/null

# App SG: Allow port 8000 ONLY from instances inside Web SG (SG-to-SG referencing)
aws ec2 authorize-security-group-ingress --group-id "$APP_SG" --protocol tcp --port 8000 --source-group "$WEB_SG" --region "$REGION" >/dev/null

echo "3. Creating Custom Stateless NACL for Private Subnet..."
NACL_ID=$(aws ec2 create-network-acl --vpc-id "$VPC_ID" --region "$REGION" \
  --tag-specifications 'ResourceType=network-acl,Tags=[{Key=Name,Value=lab03-private-nacl}]' \
  --query 'NetworkAcl.NetworkAclId' --output text)

# Rule 50: Explicitly DENY a blocked IP before Allow rules are evaluated
aws ec2 create-network-acl-entry --network-acl-id "$NACL_ID" --ingress --rule-number 50 --protocol tcp --rule-action deny \
  --cidr-block 203.0.113.50/32 --port-range From=0,To=65535 --region "$REGION"

# Rule 100: Allow inbound traffic on port 8000 from Public Subnet (10.0.1.0/24)
aws ec2 create-network-acl-entry --network-acl-id "$NACL_ID" --ingress --rule-number 100 --protocol tcp --rule-action allow \
  --cidr-block 10.0.1.0/24 --port-range From=8000,To=8000 --region "$REGION"

# Rule 110: Allow inbound Ephemeral Ports (1024-65535) for return traffic of outbound API/package calls
aws ec2 create-network-acl-entry --network-acl-id "$NACL_ID" --ingress --rule-number 110 --protocol tcp --rule-action allow \
  --cidr-block 0.0.0.0/0 --port-range From=1024,To=65535 --region "$REGION"

# Outbound Rule 100: Allow outbound HTTPS (443) for updates/AWS APIs
aws ec2 create-network-acl-entry --network-acl-id "$NACL_ID" --egress --rule-number 100 --protocol tcp --rule-action allow \
  --cidr-block 0.0.0.0/0 --port-range From=443,To=443 --region "$REGION"

# Outbound Rule 110: Allow outbound Ephemeral Ports (1024-65535) to return responses to 10.0.1.0/24
aws ec2 create-network-acl-entry --network-acl-id "$NACL_ID" --egress --rule-number 110 --protocol tcp --rule-action allow \
  --cidr-block 10.0.1.0/24 --port-range From=1024,To=65535 --region "$REGION"

# Associate custom NACL with Private Subnet (replaces default NACL association)
ASSOC_ID=$(aws ec2 describe-network-acls --filters "Name=association.subnet-id,Values=$PRIV_SUBNET" --region "$REGION" \
  --query 'NetworkAcls[0].Associations[?SubnetId==`'"$PRIV_SUBNET"'`].NetworkAclAssociationId' --output text)
aws ec2 replace-network-acl-association --association-id "$ASSOC_ID" --network-acl-id "$NACL_ID" --region "$REGION" >/dev/null

echo "--- Verification: App Security Group Ingress ---"
aws ec2 describe-security-groups --group-ids "$APP_SG" --region "$REGION" \
  --query 'SecurityGroups[0].{Name:GroupName,GroupId:GroupId,Ingress:IpPermissions[*].{Port:FromPort,SourceSG:UserIdGroupPairs[0].GroupId}}' \
  --output json

echo "--- Verification: Private NACL Rules ---"
aws ec2 describe-network-acls --network-acl-ids "$NACL_ID" --region "$REGION" \
  --query 'NetworkAcls[0].Entries[*].{Rule:RuleNumber,Egress:Egress,Action:RuleAction,CIDR:CidrBlock,Ports:PortRange}' \
  --output table
