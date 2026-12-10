# Lab 02: VPC Route Tables, Internet Gateway & NAT Gateway

## Architecture Summary
- **Region:** `ap-south-1` (Mumbai)
- **VPC (`lab02-routing-vpc`):** `10.0.0.0/16`
- **Public Subnet (`lab02-public-az1`):** `10.0.1.0/24` → associated with `lab02-public-rt` (`0.0.0.0/0` → Internet Gateway)
- **Private Subnet (`lab02-private-az1`):** `10.0.11.0/24` → associated with `lab02-private-rt` (`0.0.0.0/0` → NAT Gateway placed in `lab02-public-az1`)

## 1. Provisioning Verification (`./setup-routing.sh`)
```text
1. Creating VPC & Subnets...
2. Creating & Attaching Internet Gateway...
3. Allocating Elastic IP & Creating NAT Gateway (takes ~60-90 seconds)...
Waiting for NAT Gateway nat-01dfd1cb5cf31e1b8 to become available...
4. Configuring Public Route Table -> IGW...
5. Configuring Private Route Table -> NAT Gateway...
--- Verification: Route Tables & Active Routes ---
[
    {
        "Name": "lab02-public-rt",
        "RouteTableId": "rtb-042cca240fb44412d",
        "Routes": [
            {
                "Dest": "10.0.0.0/16",
                "Target": "local"
            },
            {
                "Dest": "0.0.0.0/0",
                "Target": "igw-0227c31bc5e32f1a3"
            }
        ]
    },
    {
        "Name": "lab02-private-rt",
        "RouteTableId": "rtb-0aa8dc7304f4a8a9b",
        "Routes": [
            {
                "Dest": "10.0.0.0/16",
                "Target": "local"
            },
            {
                "Dest": "0.0.0.0/0",
                "Target": "nat-01dfd1cb5cf31e1b8"
            }
        ]
    },
    {
        "Name": null,
        "RouteTableId": "rtb-03644f624ffa3c8aa",
        "Routes": [
            {
                "Dest": "10.0.0.0/16",
                "Target": "local"
            }
        ]
    }
]
```

## 2. Cleanup Verification (`./cleanup-routing.sh`)
```text
1. Deleting NAT Gateway & Releasing Elastic IP...
Waiting for NAT Gateway nat-01dfd1cb5cf31e1b8 to delete...
Released Elastic IP: eipalloc-036ebffb9c253a813
2. Detaching & Deleting Internet Gateway...
3. Disassociating & Deleting Custom Route Tables...
4. Deleting Subnets & VPC...
Lab 02 cleanup complete.
```