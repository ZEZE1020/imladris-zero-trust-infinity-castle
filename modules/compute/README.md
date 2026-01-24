# Compute Module

This module deploys a production-grade EKS Fargate cluster with zero-trust security, encryption, and enterprise-grade logging. It prioritizes a minimal attack surface by using Fargate (serverless containers) instead of managing EC2 nodes.

## Features

- **EKS Fargate Only**: No EC2 nodes to manage or patch
- **Zero Trust Architecture**: 
  - Private API endpoint by default
  - IRSA (IAM Roles for Service Accounts) enabled
  - Pod Identity for workload authentication
- **Encryption at Rest**: KMS encryption for cluster secrets
- **Control Plane Logging**: CloudWatch logs for API, audit, authenticator, controller manager, and scheduler
- **High Availability**: Multi-AZ deployment with automatic failover
- **Essential Addons**: VPC-CNI, CoreDNS, kube-proxy (EBS-CSI optional)
- **OIDC Integration**: Ready for external authentication providers

## Architecture

```
EKS Cluster [Private API Endpoint + Public (Optional)]
├── Fargate Profile: default (user workloads)
├── Fargate Profile: system (kube-system namespace)
├── Addons:
│   ├── vpc-cni (pod networking)
│   ├── coredns (DNS resolution)
│   ├── kube-proxy (network proxy)
│   └── ebs-csi-driver (optional, persistent volumes)
└── Control Plane Logging → CloudWatch (encrypted with KMS)
    ├── API server logs
    ├── Audit logs
    ├── Authenticator logs
    ├── Controller manager logs
    └── Scheduler logs
```

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| `env` | Environment name (prod, staging, dev) | `string` | - | yes |
| `project_name` | Project name for resource naming | `string` | `"imladris"` | no |
| `vpc_id` | VPC ID where EKS cluster will be deployed | `string` | - | yes |
| `subnet_ids` | Private subnet IDs for EKS (min 2 for HA) | `list(string)` | - | yes |
| `cluster_version` | Kubernetes version (>= 1.28) | `string` | `"1.32"` | no |
| `enable_cluster_autoscaling` | Enable cluster autoscaling for Fargate | `bool` | `true` | no |
| `enable_cluster_logging` | Enable EKS control plane logging | `bool` | `true` | no |
| `cluster_log_retention_days` | CloudWatch log retention (days) | `number` | `30` | no |
| `api_endpoint_private_access` | Enable private API endpoint | `bool` | `true` | no |
| `api_endpoint_public_access` | Enable public API endpoint | `bool` | `true` | no |
| `api_endpoint_public_access_cidrs` | CIDRs allowed for public API access | `list(string)` | `["0.0.0.0/0"]` | no |
| `enable_irsa` | Enable IAM Roles for Service Accounts | `bool` | `true` | no |
| `enable_pod_identity` | Enable EKS Pod Identity for workloads | `bool` | `true` | no |
| `fargate_profile_namespace` | Kubernetes namespace for Fargate pods | `string` | `"default"` | no |
| `enable_vpc_cni_addon` | Enable VPC CNI addon | `bool` | `true` | no |
| `enable_coredns_addon` | Enable CoreDNS addon | `bool` | `true` | no |
| `enable_kube_proxy_addon` | Enable kube-proxy addon | `bool` | `true` | no |
| `enable_ebs_csi_addon` | Enable EBS CSI driver addon | `bool` | `false` | no |
| `cost_center` | Cost center tag for billing allocation | `string` | - | yes |
| `owner` | Owner tag for resource accountability | `string` | - | yes |
| `additional_tags` | Additional tags to apply to all resources | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| `cluster_id` | The name/ID of the EKS cluster |
| `cluster_arn` | The ARN of the EKS cluster |
| `cluster_version` | Kubernetes version running on the cluster |
| `cluster_endpoint` | EKS API server endpoint |
| `cluster_security_group_id` | Security group ID attached to the cluster |
| `node_security_group_id` | Security group ID for Fargate pods |
| `cluster_oidc_issuer_url` | OIDC issuer URL for IRSA |
| `oidc_provider_arn` | ARN of the OIDC provider |
| `fargate_profile_ids` | Map of Fargate profile IDs |
| `fargate_profile_arns` | Map of Fargate profile ARNs |
| `cluster_addon_versions` | Map of addon names to versions |
| `cloudwatch_log_group_name` | CloudWatch log group for control plane logs |
| `cloudwatch_log_group_arn` | ARN of the CloudWatch log group |
| `kms_key_cluster_arn` | ARN of KMS key for cluster encryption |
| `kms_key_logs_arn` | ARN of KMS key for logs encryption |
| `configure_kubectl` | Command to configure kubectl |

## Security Highlights

### 1. Fargate-Only Deployment

- No EC2 instances to patch or secure
- AWS manages the underlying infrastructure
- Reduced attack surface for container breakouts

### 2. Encryption

```hcl
cluster_encryption_config = {
  provider_key_arn = aws_kms_key.eks_cluster.arn
  resources        = ["secrets"]
}
```

- Kubernetes secrets encrypted at rest using customer-managed KMS keys
- CloudWatch logs encrypted with separate KMS key

### 3. API Endpoint Security

Default configuration:
- **Private endpoint**: Enabled (required for zero trust)
- **Public endpoint**: Enabled but can be restricted by CIDR (configurable)

```hcl
api_endpoint_private_access = true
api_endpoint_public_access  = true
api_endpoint_public_access_cidrs = ["10.0.0.0/8"]  # Restrict to your VPC
```

### 4. IRSA (IAM Roles for Service Accounts)

Enabled by default. Allows pods to assume IAM roles with scoped permissions:

```yaml
apiVersion: v1
kind: ServiceAccount
metadata:
  name: my-app
  annotations:
    eks.amazonaws.com/role-arn: arn:aws:iam::ACCOUNT:role/my-app-role
```

### 5. Control Plane Audit Logging

All API calls logged to CloudWatch for compliance:
- API server logs
- Audit logs (every API action)
- Authenticator logs (auth attempts)
- Controller manager logs
- Scheduler logs

## Usage Example

```hcl
module "compute" {
  source = "./modules/compute"

  env          = "prod"
  project_name = "imladris"
  vpc_id       = module.networking.vpc_id
  subnet_ids   = module.networking.private_subnet_ids

  cluster_version = "1.32"

  enable_cluster_logging      = true
  cluster_log_retention_days  = 30
  api_endpoint_private_access = true
  api_endpoint_public_access  = true
  api_endpoint_public_access_cidrs = ["0.0.0.0/0"]  # For demo

  enable_irsa            = true
  enable_pod_identity    = true
  enable_vpc_cni_addon   = true
  enable_coredns_addon   = true
  enable_kube_proxy_addon = true
  enable_ebs_csi_addon   = false

  cost_center = "fintech-infrastructure"
  owner       = "platform-engineering"
}
```

## Post-Deployment Steps

### 1. Configure kubectl

```bash
aws eks update-kubeconfig --region us-east-1 --name imladris-eks-prod
```

### 2. Verify Cluster Status

```bash
kubectl get nodes
kubectl get pods -A
```

### 3. Monitor Control Plane Logs

```bash
# View API server logs
aws logs tail /aws/eks/imladris-prod/cluster --follow
```

### 4. Set Up RBAC (if needed)

```bash
# Create admin user
kubectl apply -f - <<EOF
apiVersion: v1
kind: ServiceAccount
metadata:
  name: admin-user
  namespace: kube-system
---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: admin-user
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: ClusterRole
  name: cluster-admin
subjects:
- kind: ServiceAccount
  name: admin-user
  namespace: kube-system
EOF
```

## Fintech Security Considerations

| Requirement | Implementation | Status |
|------------|-----------------|--------|
| No EC2 exposure | Fargate only | ✅ |
| Encryption at rest | KMS encryption for secrets | ✅ |
| Audit logging | CloudWatch + KMS | ✅ |
| IAM authentication | IRSA + Pod Identity | ✅ |
| Network isolation | Private subnets, Security Groups | ✅ |
| API endpoint security | Private primary, public optional | ✅ |
| High availability | Multi-AZ Fargate | ✅ |

## Cost Optimization

- **Fargate Pricing**: Pay per vCPU-second and memory-second
- **Spot Instances**: Can be used with Fargate Spot for 70% cost savings
- **Resource Requests**: Set appropriate CPU/memory requests to optimize costs
- **Log Retention**: 30 days default (adjust based on compliance needs)

## Dependencies

- terraform >= 1.5.0
- aws >= 5.0
- terraform-aws-modules/eks/aws >= 20.0
- Networking module must be deployed first

## Next Steps

1. Deploy this module after governance module
2. Deploy workload applications using kubectl
3. Configure monitoring with CloudWatch or Prometheus
4. Set up ingress controller for external traffic
5. Implement network policies for pod-to-pod communication
