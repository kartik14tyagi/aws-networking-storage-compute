#!/usr/bin/env bash
set -euo pipefail
export MSYS_NO_PATHCONV=1

REGION="ap-south-1"
AZ="ap-south-1a"
LOG_GROUP="/aws/vpc/lab04-flowlogs"
ROLE_NAME="lab04-vpc-flowlogs-role"

echo "1. Creating VPC, Private Subnet & Private Route Table..."
VPC_ID=$(aws ec2 create-vpc --cidr-block 10.0.0.0/16 --region "$REGION" \
  --tag-specifications 'ResourceType=vpc,Tags=[{Key=Name,Value=lab04-ep-vpc}]' \
  --query 'Vpc.VpcId' --output text)

PRIV_SUBNET=$(aws ec2 create-subnet --vpc-id "$VPC_ID" --cidr-block 10.0.11.0/24 --availability-zone "$AZ" --region "$REGION" \
  --tag-specifications 'ResourceType=subnet,Tags=[{Key=Name,Value=lab04-private-az1}]' \
  --query 'Subnet.SubnetId' --output text)

PRIV_RT=$(aws ec2 create-route-table --vpc-id "$VPC_ID" --region "$REGION" \
  --tag-specifications 'ResourceType=route-table,Tags=[{Key=Name,Value=lab04-private-rt}]' \
  --query 'RouteTable.RouteTableId' --output text)
aws ec2 associate-route-table --route-table-id "$PRIV_RT" --subnet-id "$PRIV_SUBNET" --region "$REGION" >/dev/null

echo "2. Creating S3 Gateway VPC Endpoint (Free private S3 routing)..."
VPCE_ID=$(aws ec2 create-vpc-endpoint \
  --vpc-id "$VPC_ID" \
  --vpc-endpoint-type Gateway \
  --service-name "com.amazonaws.${REGION}.s3" \
  --route-table-ids "$PRIV_RT" \
  --region "$REGION" \
  --tag-specifications 'ResourceType=vpc-endpoint,Tags=[{Key=Name,Value=lab04-s3-gateway-ep}]' \
  --query 'VpcEndpoint.VpcEndpointId' --output text)
echo "Created S3 Gateway Endpoint: $VPCE_ID"

echo "3. Creating CloudWatch Log Group & IAM Role for VPC Flow Logs..."
aws logs create-log-group --log-group-name "$LOG_GROUP" --region "$REGION"
aws logs put-retention-policy --log-group-name "$LOG_GROUP" --retention-in-days 1 --region "$REGION"

cat << 'POLICY' > trust-policy.json
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Principal": { "Service": "vpc-flow-logs.amazonaws.com" },
    "Action": "sts:AssumeRole"
  }]
}
POLICY

cat << 'POLICY' > flowlogs-policy.json
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Action": [
      "logs:CreateLogGroup",
      "logs:CreateLogStream",
      "logs:PutLogEvents",
      "logs:DescribeLogGroups",
      "logs:DescribeLogStreams"
    ],
    "Resource": "*"
  }]
}
POLICY

ROLE_ARN=$(aws iam create-role --role-name "$ROLE_NAME" --assume-role-policy-document file://trust-policy.json --query 'Role.Arn' --output text)
aws iam put-role-policy --role-name "$ROLE_NAME" --policy-name "lab04-flowlogs-cw-policy" --policy-document file://flowlogs-policy.json
rm -f trust-policy.json flowlogs-policy.json
sleep 8

echo "4. Enabling VPC Flow Logs (All Traffic -> CloudWatch)..."
FLOW_LOG_ID=$(aws ec2 create-flow-logs \
  --resource-type VPC \
  --resource-ids "$VPC_ID" \
  --traffic-type ALL \
  --log-group-name "$LOG_GROUP" \
  --deliver-logs-permission-arn "$ROLE_ARN" \
  --region "$REGION" \
  --tag-specifications 'ResourceType=vpc-flow-log,Tags=[{Key=Name,Value=lab04-flowlog}]' \
  --query 'FlowLogIds[0]' --output text)
echo "Created Flow Log: $FLOW_LOG_ID"

echo "--- Verification: Private Route Table (Notice S3 Prefix List Route) ---"
aws ec2 describe-route-tables --route-table-ids "$PRIV_RT" --region "$REGION" \
  --query 'RouteTables[0].Routes[*].{Dest:DestinationCidrBlock||DestinationPrefixListId,Target:GatewayId}' \
  --output json

echo "--- Verification: Active Flow Log ---"
aws ec2 describe-flow-logs --flow-log-ids "$FLOW_LOG_ID" --region "$REGION" \
  --query 'FlowLogs[0].{FlowLogId:FlowLogId,Status:FlowLogStatus,Traffic:TrafficType,LogGroup:LogGroupName}' \
  --output json
