# Lab 01: VPC CIDR Design & Subnetting

## Architecture Summary
- **Region:** `ap-south-1` (Mumbai)
- **VPC CIDR:** `10.0.0.0/16` (65,536 total IPv4 addresses, DNS hostnames enabled)
- **Public Subnet (`lab01-public-az1`):** `10.0.1.0/24` in `ap-south-1a` — **251** usable IPs (5 reserved by AWS)
- **Private App Subnet (`lab01-private-app-az1`):** `10.0.11.0/24` in `ap-south-1a` — **251** usable IPs (5 reserved by AWS)

## 1. Provisioning Verification (`./create-vpc.sh`)
```text
1. Creating VPC...
Created VPC: vpc-03b69137c2ec962d7
2. Enabling DNS Hostnames...
3. Creating Public Subnet (10.0.1.0/24)...
Created Public Subnet: subnet-038746a5a906b1612
4. Creating Private Subnet (10.0.11.0/24)...
Created Private Subnet: subnet-0fadc056a67e5bbb7
--- Verification Summary ---
------------------------------------------------------------------------------------------------------
|                                           DescribeSubnets                                          |
+-------------+---------------+---------------+-------------------------+----------------------------+
|     AZ      | AvailableIPs  |     CIDR      |          Name           |         SubnetId           |
+-------------+---------------+---------------+-------------------------+----------------------------+
|  ap-south-1a|  251          |  10.0.11.0/24 |  lab01-private-app-az1  |  subnet-0fadc056a67e5bbb7  |
|  ap-south-1a|  251          |  10.0.1.0/24  |  lab01-public-az1       |  subnet-038746a5a906b1612  |
+-------------+---------------+---------------+-------------------------+----------------------------+
```

## 2. Cleanup Verification (`./cleanup-vpc.sh`)
```text
Deleting subnets in vpc-03b69137c2ec962d7...
Deleted Subnet: subnet-0fadc056a67e5bbb7
Deleted Subnet: subnet-038746a5a906b1612
Deleting VPC vpc-03b69137c2ec962d7...
Cleanup complete.
``
