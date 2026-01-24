# Imladris Platform

A **production-ready, zero-trust AWS infrastructure** for fintech environments. Enterprise-grade Terraform code featuring VPC Lattice networking, automated security governance, and EKS Fargate containerization.

## Architecture at a Glance

```
┌─────────────────────────────────────────────────────────────┐
│        Imladris Platform - Complete Zero-Trust Stack        │
└─────────────────────────────────────────────────────────────┘

LAYER 1: NETWORKING (Foundation)
├── VPC: 10.0.0.0/16 (Multi-AZ: 3 zones)
├── Public Subnets (NAT/ALB only)
├── Private Subnets (EKS workloads)
├── Isolated Subnets (RDS databases)
└── VPC Lattice (Zero-trust service discovery)

LAYER 2: GOVERNANCE (Automated Security)
├── AWS Config Rule (SSH detection)
├── EventBridge (Real-time compliance)
├── SSM Automation (Auto-remediation)
├── Scoped IAM Policies (Least privilege)
└── SQS DLQ (Failed remediation tracking)

LAYER 3: COMPUTE (Containerized Workloads)
├── EKS Cluster (Fargate-only, no EC2)
├── 2x Fargate Profiles (default + system)
├── Essential Addons (vpc-cni, coredns, kube-proxy)
├── OIDC Provider (IRSA support)
├── Control Plane Logging (CloudWatch, 30-day retention)
└── KMS Encryption (Secrets + Logs)
```

## Project Structure

```
imladris-platform/
├── modules/                          # Reusable Terraform modules
│   ├── networking/                   # VPC, subnets, Lattice (Layer 1)
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   ├── outputs.tf
│   │   └── README.md
│   ├── governance/                   # Config, EventBridge, SSM (Layer 2)
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   ├── outputs.tf
│   │   └── README.md
│   └── compute/                      # EKS, Fargate, KMS (Layer 3)
│       ├── main.tf
│       ├── variables.tf
│       ├── outputs.tf
│       └── README.md
├── live/prod/                        # Production environment
│   ├── main.tf                       # Provider & version constraints
│   ├── networking.tf                 # Module orchestration
│   ├── variables.tf                  # Environment variables
│   ├── outputs.tf                    # Aggregated outputs
│   └── README.md                     # Deployment guide
├── docs/                             # Documentation
│   ├── README.md                     # This file
│   ├── QUICKSTART.md                 # 5-minute quick start
│   ├── DEPLOYMENT.md                 # Step-by-step deployment
│   ├── IMPLEMENTATION.md             # Technical details
│   ├── CONTRIBUTING.md               # Development guidelines
│   └── LICENSE                       # MIT License
└── verify.sh                         # Terraform validation script
```

## Key Features

### Zero Trust Architecture
- No bastion hosts (use AWS Systems Manager Session Manager)
- VPC Lattice with IAM-based authentication
- Private API endpoint required, public optional
- Security groups with least-privilege rules

### Automated Security & Compliance
- AWS Config Rule detects SSH port 22 open to internet
- EventBridge triggers real-time remediation (no manual steps)
- SSM Automation revokes non-compliant ingress rules
- Scoped IAM policies follow least-privilege principle
- SQS dead-letter queue tracks failed attempts

### Container-Ready Kubernetes
- EKS Cluster with Fargate (no EC2 nodes to manage)
- Multi-AZ high availability by default
- Essential addons: vpc-cni, coredns, kube-proxy
- OIDC provider ready for IRSA (IAM Roles for Service Accounts)
- Pod Identity for workload authentication
- Control plane audit logging (5 log types, 30-day retention)

### Enterprise Security
- KMS encryption for secrets at rest
- KMS encryption for CloudWatch logs
- S3 bucket for AWS Config snapshots (versioned, encrypted)
- FIFO SQS queue for remediation audit trail
- Default deny-all security groups

### Production-Ready
- Multi-tier networking (public/private/isolated subnets)
- Cost allocation tags (Cost Center, Owner, Environment)
- Terraform state management templates (S3 + DynamoDB)
- Comprehensive documentation and examples
- Validation and verification scripts

## Quick Start

### Prerequisites
```bash
# Install required tools
terraform version    # >= 1.5.0
aws --version       # >= 2.0
kubectl version     # >= 1.28
```

### Deploy in 5 Minutes
```bash
# 1. Navigate to production environment
cd live/prod

# 2. Initialize Terraform
terraform init

# 3. Review and plan deployment
terraform plan -out=tfplan

# 4. Apply infrastructure (15-30 minutes)
terraform apply tfplan

# 5. Configure kubectl
aws eks update-kubeconfig --region us-east-1 --name imladris-eks-prod
kubectl get nodes
```

**For detailed instructions**, see [QUICKSTART.md](QUICKSTART.md)

## Documentation

| Document | Purpose |
|----------|---------|
| [QUICKSTART.md](QUICKSTART.md) | 5-minute quick start and basic commands |
| [DEPLOYMENT.md](DEPLOYMENT.md) | Step-by-step deployment guide with troubleshooting |
| [IMPLEMENTATION.md](IMPLEMENTATION.md) | Technical implementation details and design decisions |
| [CONTRIBUTING.md](CONTRIBUTING.md) | Development standards and PR process |
| [modules/networking/README.md](modules/networking/README.md) | Networking module documentation |
| [modules/governance/README.md](modules/governance/README.md) | Governance module documentation |
| [modules/compute/README.md](modules/compute/README.md) | Compute module documentation |

## Commit Strategy

This project follows a **functional-based commit strategy** organized by infrastructure layers:

| Commit | Layer | Focus |
|--------|-------|-------|
| `8046f83` | docs | Project documentation & guidelines |
| `3e0e51a` | Layer 1 | Networking module with VPC Lattice |
| `f23dc8c` | Layer 2 | Governance module with auto-remediation |
| `772bc33` | Layer 3 | Compute module with EKS Fargate |
| `77ab4c6` | prod | Production environment orchestration |
| `f31d3d5` | chore | Build & verification tools |

**Benefits:**
- [x] Independent layer deployment
- [x] Clear separation of concerns
- [x] Easy to review and bisect
- [x] Flexible rollback capability
- [x] Self-documenting git history

## Resource Summary

| Component | Count | Details |
|-----------|-------|---------|
| **VPC** | 1 | 10.0.0.0/16 with 9 subnets (3 AZs) |
| **NAT Gateways** | 3 | 1 per AZ for HA |
| **EKS Cluster** | 1 | Fargate-only, Kubernetes 1.32+ |
| **Fargate Profiles** | 2 | default (workloads) + system (kube-system) |
| **Security Groups** | 3+ | Lattice, EKS, cluster, node |
| **IAM Roles** | 6+ | Config, EventBridge, SSM, EKS, OIDC |
| **KMS Keys** | 2+ | Cluster secrets, logs encryption |
| **CloudWatch Log Groups** | 2+ | EKS control plane, remediation events |
| **S3 Buckets** | 1 | AWS Config snapshots |
| **SQS Queues** | 1 | Remediation DLQ (FIFO) |
| **Total AWS Resources** | ~70 | Across all modules |

## Security Posture

| Requirement | Implementation | Status |
|-------------|-----------------|--------|
| **Zero Trust** | Lattice + IAM + private endpoints | [x] |
| **Encryption at Rest** | KMS encryption for secrets & logs | [x] |
| **Audit Logging** | CloudWatch + Config + EventBridge | [x] |
| **Automated Remediation** | SSM + EventBridge (no manual review) | [x] |
| **Network Isolation** | Multi-tier subnets + security groups | [x] |
| **Least Privilege IAM** | Scoped roles with conditions | [x] |
| **No Bastion Hosts** | SSM Session Manager only | [x] |
| **Reduced Attack Surface** | Fargate-only (no EC2 to patch) | [x] |

## Cost Estimation

**Baseline monthly cost** (without workloads):
- NAT Gateways: ~$45
- EKS Control Plane: $73
- EKS Addons: ~$10
- CloudWatch Logs: $10-20
- AWS Config: ~$5

**Total: ~$150/month** (add ~$0.06/vCPU-hr + $0.01/GB-hr for Fargate workloads)

## Deployment Workflow

```mermaid
graph LR
    A["Layer 1: Networking<br/>(VPC, Subnets, Lattice)"] --> B["Layer 2: Governance<br/>(Config, Events, Remediation)"]
    B --> C["Layer 3: Compute<br/>(EKS, Fargate, Logging)"]
    C --> D["Deploy Applications<br/>(kubectl apply)"]
    
    style A fill:#e1f5ff
    style B fill:#fff3e0
    style C fill:#f3e5f5
    style D fill:#e8f5e9
```

## Development

### Validate Code
```bash
# Format Terraform code
terraform fmt -recursive

# Validate syntax
cd live/prod
terraform validate

# Run verification script
./verify.sh
```

### Add New Features
1. Create feature branch: `git checkout -b feature/your-feature`
2. Make changes to appropriate module
3. Test with `terraform plan`
4. Follow commit guidelines in [CONTRIBUTING.md](CONTRIBUTING.md)
5. Submit PR with detailed description

## Checklist for Initial Setup

- [ ] Read [QUICKSTART.md](QUICKSTART.md) for 5-minute start
- [ ] Review [DEPLOYMENT.md](DEPLOYMENT.md) for detailed steps
- [ ] Configure AWS credentials: `aws configure`
- [ ] Navigate to `live/prod`
- [ ] Run `terraform init`
- [ ] Run `terraform plan` to review changes
- [ ] Run `terraform apply` to deploy
- [ ] Configure kubectl: `aws eks update-kubeconfig ...`
- [ ] Verify with `kubectl get nodes`
- [ ] Monitor logs: `aws logs tail /aws/eks/imladris-prod/cluster`

## Support & Troubleshooting

**Common Issues:**
- EKS cluster stuck in "Creating" → Check CloudWatch logs
- Fargate pods not scheduling → Verify Fargate profiles exist
- kubectl access denied → Re-run kubeconfig command

**For detailed troubleshooting**, see [DEPLOYMENT.md](DEPLOYMENT.md#troubleshooting)

## Next Steps

1. **Quick Start** → [QUICKSTART.md](QUICKSTART.md) (5 minutes)
2. **Full Deployment** → [DEPLOYMENT.md](DEPLOYMENT.md) (30-45 minutes)
3. **Implementation Details** → [IMPLEMENTATION.md](IMPLEMENTATION.md)
4. **Fintech Compliance** → Review security posture above
5. **Application Deployment** → Deploy your apps to EKS

## License

This project is licensed under the [MIT License](LICENSE).

## Contributing

Please see [CONTRIBUTING.md](CONTRIBUTING.md) for:
- Development standards
- Code style guidelines
- PR process
- Security best practices

---

**Status**: [COMPLETE] Production-Ready  
**Last Updated**: January 24, 2026  
**Terraform Version**: >= 1.5.0  
**AWS Provider**: >= 5.0
