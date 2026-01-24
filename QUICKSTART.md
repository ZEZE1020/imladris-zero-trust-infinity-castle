# Quick Start Guide: Imladris-Platform

Get your bank-grade AWS infrastructure running in 5 simple steps.

## Prerequisites (5 minutes)

```bash
# Install Terraform >= 1.5.0
# Install AWS CLI >= 2.0
# Install kubectl >= 1.28

# Verify installations
terraform version
aws --version
kubectl version --client

# Configure AWS credentials
aws configure
# Enter: Access Key, Secret Key, Region (us-east-1), Output (json)
```

## Step 1: Navigate to Production Config

```bash
cd imladris-platform/live/prod
```

## Step 2: Initialize Terraform

```bash
terraform init

# Output should show:
# Terraform has been successfully configured!
```

## Step 3: Review & Plan

```bash
# View default configuration
cat variables.tf | grep "default ="

# Plan deployment (15-30 min)
terraform plan -out=tfplan

# Review the plan, look for:
# - 1x VPC with 9 subnets
# - 3x NAT Gateways
# - 1x EKS cluster with Fargate
# - AWS Config + EventBridge governance
```

## Step 4: Deploy (15-30 minutes)

```bash
# Apply the plan
terraform apply tfplan

# Watch the deployment progress
# Key milestones:
# 1. VPC creation (2-3 min)
# 2. NAT Gateways (5 min)
# 3. EKS cluster (10-15 min)
# 4. Fargate profiles (3-5 min)
# 5. Addons (5 min)
```

## Step 5: Verify & Configure kubectl

```bash
# Display cluster information
terraform output deployment_summary

# Configure kubectl
aws eks update-kubeconfig --region us-east-1 --name imladris-eks-prod

# Verify cluster access
kubectl get nodes
kubectl get pods -A

# Should see system pods running on Fargate
```

---

## Common Next Steps

### Deploy Your First Application

```bash
# Create a deployment
kubectl apply -f - <<YAML
apiVersion: apps/v1
kind: Deployment
metadata:
  name: my-app
spec:
  replicas: 3
  selector:
    matchLabels:
      app: my-app
  template:
    metadata:
      labels:
        app: my-app
    spec:
      containers:
      - name: app
        image: nginx:latest
        resources:
          requests:
            memory: "128Mi"
            cpu: "100m"
          limits:
            memory: "256Mi"
            cpu: "250m"
YAML

# Verify deployment
kubectl get deployments
kubectl get pods
```

### Monitor Control Plane Logs

```bash
# View EKS logs
CLUSTER_NAME=$(terraform output -raw eks_cluster_id)
aws logs tail /aws/eks/$CLUSTER_NAME/cluster --follow
```

### Check Security Compliance

```bash
# Check Config rule status
aws configservice describe-compliance-by-config-rule

# Trigger remediation test (intentionally create non-compliant SG)
# Config rule will auto-remediate within seconds
```

### Restrict API Endpoint Access

```bash
# Edit variables.tf, change:
# api_endpoint_public_access_cidrs = ["10.0.0.0/8"]

# Or apply directly:
terraform apply -var='api_endpoint_public_access_cidrs=["203.0.113.0/24"]'
```

---

## Troubleshooting

### EKS Cluster Stuck in "Creating"
```bash
aws eks describe-cluster --name imladris-eks-prod \
  --query 'cluster.status'
```

### Fargate Pods Not Scheduling
```bash
# Check pod status
kubectl describe pod <pod-name>

# Check Fargate profiles
aws eks list-fargate-profiles --cluster-name imladris-eks-prod
```

### kubectl Access Denied
```bash
# Re-configure kubeconfig
aws eks update-kubeconfig --region us-east-1 --name imladris-eks-prod --force
```

---

## Cleanup (Destroy All Resources)

```bash
# WARNING: This deletes everything!

terraform destroy

# Verify cleanup
aws ec2 describe-vpcs --filters "Name=tag:Project,Values=imladris"
```

---

## Cost Estimation

**Baseline monthly cost** (without Fargate workloads):
- NAT Gateways: ~$45
- EKS Control Plane: $73
- EKS Addons: ~$10
- CloudWatch Logs: $10-20
- AWS Config: ~$5
- **TOTAL: ~$150/month**

Fargate workloads add ~$0.06/vCPU-hour + $0.01/GB-hour

---

## Key Resources

- [Full README](./README.md) - Architecture and features
- [Deployment Guide](./DEPLOYMENT.md) - Detailed steps and troubleshooting
- [Implementation Details](./IMPLEMENTATION.md) - What was built
- [Contributing Guidelines](./CONTRIBUTING.md) - Development standards
- Module Docs: See each module's README

---

## Support

For issues:
1. Check the [Troubleshooting](./DEPLOYMENT.md#troubleshooting) section
2. Review module-specific READMEs
3. Check AWS documentation for service-specific issues

---

**Estimated Time**: 45-60 minutes (including deployment)  
**Difficulty**: Intermediate  
**AWS Region**: us-east-1 (configurable)
