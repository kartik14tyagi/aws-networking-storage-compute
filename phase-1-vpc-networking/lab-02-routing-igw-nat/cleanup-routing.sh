#!/usr/bin/env bash
set -euo pipefail

REGION="ap-south-1"
VPC_ID=$(aws ec2 describe-vpcs --filters "Name=tag:Name,Values=lab02-routing-vpc" --region "$REGION" --query 'Vpcs[0].VpcId' --output text)

if [ "$VPC_ID" == "None" ] || [ -z "$VPC_ID" ]; then
  echo "No lab02-routing-vpc found."
  exit 0
fi

echo "1. Deleting NAT Gateway & Releasing Elastic IP..."
NAT_ID=$(aws ec2 describe-nat-gateways --filter "Name=vpc-id,Values=$VPC_ID" "Name=state,Values=available,pending" --region "$REGION" --query 'NatGateways[0].NatGatewayId' --output text)
EIP_ALLOC=$(aws ec2 describe-nat-gateways --filter "Name=vpc-id,Values=$VPC_ID" --region "$REGION" --query 'NatGateways[0].NatGatewayAddresses[0].AllocationId' --output text)

if [ "$NAT_ID" != "None" ] && [ -n "$NAT_ID" ]; then
  aws ec2 delete-nat-gateway --nat-gateway-id "$NAT_ID" --region "$REGION" >/dev/null
  echo "Waiting for NAT Gateway $NAT_ID to delete..."
  aws ec2 wait nat-gateway-deleted --nat-gateway-ids "$NAT_ID" --region "$REGION"
fi

if [ "$EIP_ALLOC" != "None" ] && [ -n "$EIP_ALLOC" ]; then
  aws ec2 release-address --allocation-id "$EIP_ALLOC" --region "$REGION"
  echo "Released Elastic IP: $EIP_ALLOC"
fi

echo "2. Detaching & Deleting Internet Gateway..."
IGW_ID=$(aws ec2 describe-internet-gateways --filters "Name=attachment.vpc-id,Values=$VPC_ID" --region "$REGION" --query 'InternetGateways[0].InternetGatewayId' --output text)
if [ "$IGW_ID" != "None" ] && [ -n "$IGW_ID" ]; then
  aws ec2 detach-internet-gateway --internet-gateway-id "$IGW_ID" --vpc-id "$VPC_ID" --region "$REGION"
  aws ec2 delete-internet-gateway --internet-gateway-id "$IGW_ID" --region "$REGION"
fi

echo "3. Disassociating & Deleting Custom Route Tables..."
for RT_ID in $(aws ec2 describe-route-tables --filters "Name=vpc-id,Values=$VPC_ID" --region "$REGION" --query 'RouteTables[?Associations[0].Main!=`true`].RouteTableId' --output text); do
  for ASSOC_ID in $(aws ec2 describe-route-tables --route-table-ids "$RT_ID" --region "$REGION" --query 'RouteTables[0].Associations[*].RouteTableAssociationId' --output text); do
    aws ec2 disassociate-route-table --association-id "$ASSOC_ID" --region "$REGION"
  done
  aws ec2 delete-route-table --route-table-id "$RT_ID" --region "$REGION"
done

echo "4. Deleting Subnets & VPC..."
for SUB_ID in $(aws ec2 describe-subnets --filters "Name=vpc-id,Values=$VPC_ID" --region "$REGION" --query 'Subnets[*].SubnetId' --output text); do
  aws ec2 delete-subnet --subnet-id "$SUB_ID" --region "$REGION"
done
aws ec2 delete-vpc --vpc-id "$VPC_ID" --region "$REGION"
echo "Lab 02 cleanup complete."
