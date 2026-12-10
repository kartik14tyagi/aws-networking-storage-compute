#!/usr/bin/env bash
set -euo pipefail
export MSYS_NO_PATHCONV=1

REGION="ap-south-1"
LOG_GROUP="/aws/vpc/lab04-flowlogs"
ROLE_NAME="lab04-vpc-flowlogs-role"

VPC_ID=$(aws ec2 describe-vpcs --filters "Name=tag:Name,Values=lab04-ep-vpc" --region "$REGION" --query 'Vpcs[0].VpcId' --output text)
if [ "$VPC_ID" == "None" ] || [ -z "$VPC_ID" ]; then
  echo "No lab04-ep-vpc found."
  exit 0
fi

echo "1. Deleting VPC Flow Logs..."
FL_IDS=$(aws ec2 describe-flow-logs --filter "Name=resource-id,Values=$VPC_ID" --region "$REGION" --query 'FlowLogs[*].FlowLogId' --output text)
if [ "$FL_IDS" != "None" ] && [ -n "$FL_IDS" ]; then
  aws ec2 delete-flow-logs --flow-log-ids $FL_IDS --region "$REGION" >/dev/null
  echo "Deleted Flow Logs: $FL_IDS"
fi

echo "2. Deleting VPC Endpoint..."
VPCE_IDS=$(aws ec2 describe-vpc-endpoints --filters "Name=vpc-id,Values=$VPC_ID" --region "$REGION" --query 'VpcEndpoints[*].VpcEndpointId' --output text)
if [ "$VPCE_IDS" != "None" ] && [ -n "$VPCE_IDS" ]; then
  aws ec2 delete-vpc-endpoints --vpc-endpoint-ids $VPCE_IDS --region "$REGION" >/dev/null
  echo "Deleted VPC Endpoints: $VPCE_IDS"
fi

echo "3. Deleting CloudWatch Log Group & IAM Role..."
aws logs delete-log-group --log-group-name "$LOG_GROUP" --region "$REGION" 2>/dev/null || true
aws iam delete-role-policy --role-name "$ROLE_NAME" --policy-name "lab04-flowlogs-cw-policy" 2>/dev/null || true
aws iam delete-role --role-name "$ROLE_NAME" 2>/dev/null || true

echo "4. Disassociating Route Table, Deleting Subnets & VPC..."
for RT_ID in $(aws ec2 describe-route-tables --filters "Name=vpc-id,Values=$VPC_ID" --region "$REGION" --query 'RouteTables[?Associations[0].Main!=`true`].RouteTableId' --output text); do
  for ASSOC_ID in $(aws ec2 describe-route-tables --route-table-ids "$RT_ID" --region "$REGION" --query 'RouteTables[0].Associations[*].RouteTableAssociationId' --output text); do
    aws ec2 disassociate-route-table --association-id "$ASSOC_ID" --region "$REGION"
  done
  aws ec2 delete-route-table --route-table-id "$RT_ID" --region "$REGION"
done

for SUB_ID in $(aws ec2 describe-subnets --filters "Name=vpc-id,Values=$VPC_ID" --region "$REGION" --query 'Subnets[*].SubnetId' --output text); do
  aws ec2 delete-subnet --subnet-id "$SUB_ID" --region "$REGION"
done
aws ec2 delete-vpc --vpc-id "$VPC_ID" --region "$REGION"
echo "Lab 04 cleanup complete."
