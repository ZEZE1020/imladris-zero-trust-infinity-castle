# Production Environment Configuration

Configuration for the imladris-platform production environment instantiation.

## Quick Start

### 1. Initialize Terraform

```bash
cd live/prod
terraform init
```

### 2. Plan Deployment

```bash
terraform plan -out=tfplan
```

### 3. Apply Configuration

```bash
terraform apply tfplan
```

### 4. Configure kubectl

```bash
aws eks update-kubeconfig --region us-east-1 --name imladris-eks-prod
kubectl get nodes
```

## File Structure

```
live/prod/
├── main.tf              # Root module composition
├── networking.tf        # Networking module instantiation
├── variables.tf         # Input variables with defaults
├── outputs.tf           # Output definitions
└── README.md            # This file
```

## Default Configuration

| Component | Setting | Value |
|-----------|---------|-------|
| **Region** | AWS Region | `us-east-1` |
| **Environment** | Environment Tag | `prod` |
| **VPC CIDR** | VPC CIDR Block | `10.0.0.0/16` |
| **Subnets** | Public / Private / Isolated | 3 per tier, 3 AZs |
| **NAT Gateway** | HA Configuration | 1 per AZ |
| **VPC Lattice** | Zero-Trust Networking | Enabled |
| **EKS Version** | Kubernetes Version | 1.32 |
| **EKS API Endpoint** | Private + Public | Both enabled |
| **Fargate Logging** | Control Plane Logs | 30-day retention |
| **IRSA** | Pod IAM Auth | Enabled |
| **Config Rule** | SSH Port Detection | Enabled |
| **Auto Remediation** | EventBridge → SSM | Enabled |

## Customization

### Change AWS Region

Edit `variables.tf` or use `-var`:

```bash
terraform apply -var="aws_region=us-west-2"
```

### Restrict API Endpoint Access

```bash
terraform apply -var='api_endpoint_public_access_cidrs=["203.0.113.0/24"]'
```

### Single NAT Gateway (Cost Optimization)

```bash
terraform apply -var="single_nat_gateway=true"
```

### Disable Automatic Remediation (Manual Reviews Only)

```bash
terraform apply -var="remediation_enabled=false"
```

## Outputs

After successful deployment, Terraform outputs include:

- **VPC Configuration**: VPC ID, subnets, NAT gateways
- **EKS Cluster**: Cluster ID, endpoint, OIDC provider ARN
- **Governance**: EventBridge rule ARN, Config rule ARN
- **kubectl Configuration**: Command to configure kubectl

Access outputs with:

```bash
terraform output
terraform output eks_cluster_id
```

## State Management

### Local State (Development)

By default, state is stored locally in `terraform.tfstate`. Use for testing only.

### Remote State (Production - Recommended)

Uncomment the `backend` block in `main.tf` and create the S3 bucket and DynamoDB table first:

```bash
# Create S3 bucket for state
aws s3api create-bucket --bucket imladris-platform-tfstate-prod-ACCOUNT_ID --region us-east-1
aws s3api put-bucket-versioning --bucket imladris-platform-tfstate-prod-ACCOUNT_ID --versioning-configuration Status=Enabled
aws s3api put-bucket-encryption --bucket imladris-platform-tfstate-prod-ACCOUNT_ID \
  --server-side-encryption-configuration '{
    "Rules": [{
      "ApplyServerSideEncryptionByDefault": {
        "SSEAlgorithm": "AES256"
      }
    }]
  }'

# Create DynamoDB table for locking
aws dynamodb create-table \
  --table-name imladris-platform-tflock-prod \
  --attribute-definitions AttributeName=LockID,AttributeType=S \
  --key-schema AttributeName=LockID,KeyType=HASH \
  --provisioned-throughput ReadCapacityUnits=5,WriteCapacityUnits=5
```

Then uncomment the backend configuration in `main.tf` and run:

```bash
terraform init
```

## Cost Estimation

Run cost estimation before deployment:

```bash
terraform plan -json | jq '[.resource_changes[] | select(.type != "null") | .address] | group_by(split("_")[0]) | map({(.[0] | split("_")[0]): length})'
```

### Estimated Monthly Costs (Production, us-east-1)

| Component | Service | Estimate |
|-----------|---------|----------|
| **Networking** | VPC + NAT + VPC Lattice | ~$45 |
| **EKS** | Control Plane + Addons | ~$73 |
| **Fargate** | vCPU + Memory (variable) | $0.06/vCPU-hr + $0.01/GB-hr |
| **Logging** | CloudWatch Logs (30 days) | ~$10-20 |
| **Config** | AWS Config + Config Rules | ~$5 |
| **EventBridge** | Compliance Rules + Events | ~$1 |
| **KMS** | Key usage | ~$1 |

**Total (without Fargate workloads)**: ~$135-155/month

## Troubleshooting

### Terraform State Lock Timeout

```bash
# Release stuck lock (use with caution)
terraform force-unlock LOCK_ID
```

### EKS Cluster Access Denied

```bash
# Update kubeconfig and check context
aws eks update-kubeconfig --name imladris-eks-prod --region us-east-1
kubectl config current-context
kubectl auth can-i get pods --as system:serviceaccount:default:default
```

### Config Rule Not Detecting Non-Compliance

```bash
# Re-evaluate Config rule
aws configservice start-config-rules-evaluation --config-rule-names imladris-restricted-common-ports-prod
```

### Failed Remediation Tracking

```bash
# Check SQS DLQ for failed remediation attempts
aws sqs receive-message --queue-url $(terraform output -raw remediation_dlq_url)
```

## Cleanup

To destroy all resources:

```bash
terraform destroy
```

**Warning**: This will delete:
- EKS cluster and workloads
- VPC and all subnets
- S3 buckets (may require empty bucket first)
- RDS databases (if deployed)
- All security groups and IAM roles

## Security Best Practices

1. **Enable Remote State**: Move to S3 + DynamoDB backend
2. **Restrict API Access**: Update `api_endpoint_public_access_cidrs`
3. **Monitor Logs**: Review CloudWatch logs regularly
4. **Audit Compliance**: Use AWS Config dashboard
5. **Enable GuardDuty**: Detect threats in your EKS cluster
6. **Use IRSA**: Don't use node IAM roles, use Pod Identity instead

## Support & Documentation

- [Imladris Platform README](../../README.md)
- [Networking Module](../../modules/networking/README.md)
- [Governance Module](../../modules/governance/README.md)
- [Compute Module](../../modules/compute/README.md)
- [AWS EKS Best Practices](https://aws.github.io/aws-eks-best-practices/)
- [Fintech Compliance Framework](https://aws.amazon.com/financial-services/)
