# Lab 03: Chained Security Groups & Stateless Network ACLs

## Architecture Summary
- **Region:** `ap-south-1` (Mumbai)
- **VPC (`lab03-sec-vpc`):** `10.0.0.0/16`
- **Chained Security Groups (Stateful):**
  - `lab03-web-sg` (`sg-0a0d8697a2da935d5`): Allows inbound TCP `80` from `0.0.0.0/0`
  - `lab03-app-sg` (`sg-09626cbf872bf961b`): Allows inbound TCP `8000` **only** from `lab03-web-sg`
- **Custom Private NACL (`lab03-private-nacl` - Stateless):**
  - Inbound Rule `50`: Explicit `DENY` for `203.0.113.50/32` (evaluated before Allow rules)
  - Inbound Rule `100`: `ALLOW` TCP `8000` from Public Subnet (`10.0.1.0/24`)
  - Inbound Rule `110`: `ALLOW` Ephemeral Ports (`1024-65535`) for return traffic of outbound calls
  - Outbound Rule `100`: `ALLOW` TCP `443` to `0.0.0.0/0`
  - Outbound Rule `110`: `ALLOW` Ephemeral Ports (`1024-65535`) to `10.0.1.0/24` for HTTP response packets

## 1. Provisioning & Security Verification (`./setup-security.sh`)
```text
1. Creating VPC & Subnets...
2. Creating Chained Security Groups (Web Tier -> App Tier)...
3. Creating Custom Stateless NACL for Private Subnet...
--- Verification: App Security Group Ingress ---
{
    "Name": "lab03-app-sg",
    "GroupId": "sg-09626cbf872bf961b",
    "Ingress": [
        {
            "Port": 8000,
            "SourceSG": "sg-0a0d8697a2da935d5"
        }
    ]
}
```

## 2. Cleanup Verification (`./cleanup-security.sh`)
```text
1. Re-associating Private Subnet to Default NACL & Deleting Custom NACL...
Deleted Custom NACL: acl-...
2. Deleting Custom Security Groups...
Deleted Security Group: lab03-app-sg (sg-09626cbf872bf961b)
Deleted Security Group: lab03-web-sg (sg-0a0d8697a2da935d5)
3. Deleting Subnets & VPC...
Lab 03 cleanup complete.
```