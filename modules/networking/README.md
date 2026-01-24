# Networking Module

This module creates a secure, zero-trust VPC foundation with VPC Lattice service discovery and networking.

## Features

- **Multi-tier Subnet Architecture**: Public (NAT/ALB), Private (EKS), and Isolated (RDS) subnets
- **VPC Lattice Integration**: Built-in service discovery and mesh networking without VPN complexity
- **Zero Trust Security**: 
  - No bastion hosts (SSM Session Manager for access)
  - IAM-based authentication for Lattice
  - Security groups with least-privilege rules
- **High Availability**: Multi-AZ deployment with automatic NAT Gateway failover
- **Enterprise Tagging**: Comprehensive tagging for cost allocation and compliance

## Architecture

```
VPC [vpc_cidr]
├── Public Subnets (Multi-AZ) → NAT Gateways → Internet Gateway
│   └── Used for: Load Balancers, NAT Gateways only
├── Private Subnets (Multi-AZ) → NAT Gateways (egress only)
│   ├── Used for: EKS Fargate workloads
│   └── Tags: kubernetes.io/role/internal-elb = 1
├── Isolated Subnets (Multi-AZ) → No internet route
│   └── Used for: RDS databases
└── VPC Lattice Service Network
    └── Enables: Zero-trust service discovery and mesh networking
```

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| `env` | Environment name (prod, staging, dev) | `string` | - | yes |
| `project_name` | Project name for resource naming | `string` | `"imladris"` | no |
| `vpc_cidr` | CIDR block for the VPC | `string` | - | yes |
| `public_subnet_cidrs` | CIDR blocks for public subnets | `list(string)` | - | yes |
| `private_subnet_cidrs` | CIDR blocks for private subnets (EKS) | `list(string)` | - | yes |
| `isolated_subnet_cidrs` | CIDR blocks for isolated subnets (RDS) | `list(string)` | - | yes |
| `availability_zones` | Availability zones for subnet distribution | `list(string)` | - | yes |
| `enable_nat_gateway` | Enable NAT Gateway for private egress | `bool` | `true` | no |
| `single_nat_gateway` | Use single NAT Gateway for all AZs | `bool` | `false` | no |
| `enable_vpn_gateway` | Enable VPN Gateway (not recommended) | `bool` | `false` | no |
| `enable_dns_hostnames` | Enable DNS hostnames in VPC | `bool` | `true` | no |
| `enable_dns_support` | Enable DNS support in VPC | `bool` | `true` | no |
| `enable_vpc_lattice` | Enable VPC Lattice for zero-trust networking | `bool` | `true` | no |
| `cost_center` | Cost center tag for billing allocation | `string` | - | yes |
| `owner` | Owner tag for resource accountability | `string` | - | yes |
| `additional_tags` | Additional tags to apply to all resources | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| `vpc_id` | The ID of the VPC |
| `vpc_cidr_block` | The CIDR block of the VPC |
| `private_subnet_ids` | List of private subnet IDs (for EKS) |
| `public_subnet_ids` | List of public subnet IDs |
| `isolated_subnet_ids` | List of isolated subnet IDs (for RDS) |
| `nat_gateway_ids` | List of NAT Gateway IDs |
| `nat_gateway_public_ips` | List of NAT Gateway public IPs |
| `vpclattice_service_network_id` | VPC Lattice service network ID |
| `vpclattice_service_network_arn` | VPC Lattice service network ARN |
| `lattice_security_group_id` | Lattice security group ID |
| `eks_security_group_id` | EKS security group ID |
| `availability_zones` | List of availability zones used |

## Security Considerations

1. **No Bastion Hosts**: SSH access to EC2 instances is disabled. Use AWS Systems Manager Session Manager instead.
2. **VPC Lattice Auth**: All service-to-service communication requires IAM authentication.
3. **Isolated Subnets**: RDS databases are placed in isolated subnets with no internet route.
4. **Security Groups**: Implement least-privilege rules—only necessary traffic is allowed.
5. **VPC Flow Logs**: Can be enabled for audit trails (currently disabled for cost optimization).

## Usage Example

```hcl
module "networking" {
  source = "./modules/networking"

  env            = "prod"
  project_name   = "imladris"
  vpc_cidr       = "10.0.0.0/16"
  availability_zones = ["us-east-1a", "us-east-1b", "us-east-1c"]

  public_subnet_cidrs   = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
  private_subnet_cidrs  = ["10.0.11.0/24", "10.0.12.0/24", "10.0.13.0/24"]
  isolated_subnet_cidrs = ["10.0.21.0/24", "10.0.22.0/24", "10.0.23.0/24"]

  enable_nat_gateway  = true
  single_nat_gateway  = false
  enable_vpc_lattice  = true

  cost_center = "fintech-infrastructure"
  owner       = "platform-engineering"
}
```

## Dependencies

- terraform >= 1.5.0
- aws >= 5.0
- terraform-aws-modules/vpc/aws >= 5.0

## Next Steps

1. Deploy this module first to establish the networking foundation
2. Deploy the `governance` module to enable automated security remediation
3. Deploy the `compute` module (EKS) to establish the container platform
