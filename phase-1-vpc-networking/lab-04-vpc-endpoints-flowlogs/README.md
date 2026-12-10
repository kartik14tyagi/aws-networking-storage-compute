# Lab 04: S3 Gateway VPC Endpoint & VPC Flow Logs

## Architecture Summary
- **Region:** `ap-south-1` (Mumbai)
- **VPC (`lab04-ep-vpc`):** `10.0.0.0/16`
- **Private Subnet & Route Table:** `10.0.11.0/24` associated with `lab04-private-rt`
- **S3 Gateway Endpoint (`vpce-0ac3da601cb2701d9`):** Injects AWS S3 prefix-list route (`pl-78a54011`) directly into `lab04-private-rt` so private instances reach S3 over the AWS backbone at zero NAT Gateway cost.
- **VPC Flow Logs (`fl-0446f0f23402e8367`):** Captures `ALL` network traffic metadata to CloudWatch Log Group `/aws/vpc/lab04-flowlogs` via IAM role `lab04-vpc-flowlogs-role`.

## 1. Provisioning Verification (`./setup-endpoints-flowlogs.sh`)
```text
1. Creating VPC, Private Subnet & Private Route Table...
2. Creating S3 Gateway VPC Endpoint (Free private S3 routing)...
Created S3 Gateway Endpoint: vpce-0ac3da601cb2701d9
3. Creating CloudWatch Log Group & IAM Role for VPC Flow Logs...
4. Enabling VPC Flow Logs (All Traffic -> CloudWatch)...
Created Flow Log: fl-0446f0f23402e8367
--- Verification: Private Route Table (Notice S3 Prefix List Route) ---
[
    {
        "Dest": "10.0.0.0/16",
        "Target": "local"
    },
    {
        "Dest": "pl-78a54011",
        "Target": "vpce-0ac3da601cb2701d9"
    }
]

--- Verification: Active Flow Log ---
{
    "FlowLogId": "fl-0446f0f23402e8367",
    "Status": "ACTIVE",
    "Traffic": "ALL",
    "LogGroup": "/aws/vpc/lab04-flowlogs"
}
```

## 2. Cleanup Verification (`./cleanup-endpoints-flowlogs.sh`)
```text
1. Deleting VPC Flow Logs...
Deleted Flow Logs: fl-0446f0f23402e8367
2. Deleting VPC Endpoint...
Deleted VPC Endpoints: vpce-0ac3da601cb2701d9
3. Deleting CloudWatch Log Group & IAM Role...
4. Disassociating Route Table, Deleting Subnets & VPC...
Lab 04 cleanup complete.
```