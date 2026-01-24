# Deployment Guide: Imladris Platform

Complete step-by-step guide for deploying the imladris-platform to AWS.

## Table of Contents

1. [Pre-Deployment Checklist](#pre-deployment-checklist)
2. [Prerequisites](#prerequisites)
3. [Deployment Steps](#deployment-steps)
4. [Post-Deployment Validation](#post-deployment-validation)
5. [Troubleshooting](#troubleshooting)
6. [Cost & Cleanup](#cost--cleanup)

---

## Pre-Deployment Checklist

Before you begin, ensure you have:

- [ ] AWS Account with appropriate permissions (see IAM Permissions below)
- [ ] Git installed and repository cloned
- [ ] Terraform >= 1.5.0 installed
- [ ] AWS CLI >= 2.0 configured with credentials
- [ ] kubectl >= 1.28 installed
- [ ] 30-45 minutes for initial deployment
- [ ] Understanding of the architecture (see README.md)

## Prerequisites

### 1. Install Required Tools

#### macOS

```bash
# Install Homebrew (if not already installed)
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# Install Terraform
brew tap hashicorp/tap
brew install hashicorp/tap/terraform

# Install AWS CLI
brew install awscli

# Install kubectl
brew install kubectl

# Install aws-iam-authenticator
brew install aws-iam-authenticator

# Verify installations
terraform version    # >= 1.5.0
aws --version       # >= 2.0
kubectl version --client
```

#### Linux (Ubuntu/Debian)

```bash
# Update package manager
sudo apt-get update

# Install Terraform
wget https://releases.hashicorp.com/terraform/1.7.0/terraform_1.7.0_linux_amd64.zip
unzip terraform_1.7.0_linux_amd64.zip
sudo mv terraform /usr/local/bin/

# Install AWS CLI
sudo apt-get install -y awscli

# Install kubectl
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo mv kubectl /usr/local/bin/
sudo chmod +x /usr/local/bin/kubectl

# Verify installations
terraform version
aws --version
kubectl version --client
```

#### Windows (PowerShell)

```powershell
# Install Chocolatey (if not already installed)
Set-ExecutionPolicy Bypass -Scope Process -Force; `
  [System.Net.ServicePointManager]::SecurityProtocol = `
  [System.Net.ServicePointManager]::SecurityProtocol -bor 3072; `
  iex ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))

# Install Terraform
choco install terraform

# Install AWS CLI
choco install awscli

# Install kubectl
choco install kubernetes-cli

# Verify installations
terraform version
aws --version
kubectl version --client
```

### 2. Configure AWS Credentials

```bash
# Option A: Interactive configuration
aws configure

# When prompted, enter:
# AWS Access Key ID: [your-key-id]
# AWS Secret Access Key: [your-secret-key]
# Default region name: us-east-1
# Default output format: json

# Option B: Using environment variables
export AWS_ACCESS_KEY_ID="your-access-key"
export AWS_SECRET_ACCESS_KEY="your-secret-key"
export AWS_DEFAULT_REGION="us-east-1"

# Option C: Using AWS SSO
aws sso login --profile production

# Verify configuration
aws sts get-caller-identity
```

### 3. Required IAM Permissions

The IAM user/role deploying this must have permissions for:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "ec2:*",
        "vpc:*",
        "elasticloadbalancing:*",
        "eks:*",
        "iam:*",
        "kms:*",
        "s3:*",
        "config:*",
        "events:*",
        "ssm:*",
        "logs:*",
        "cloudwatch:*",
        "sqs:*",
        "tls:*"
      ],
      "Resource": "*"
    }
  ]
}
```

Or use the AWS-managed policy:

```bash
aws iam attach-user-policy \
  --user-name your-username \
  --policy-arn arn:aws:iam::aws:policy/AdministratorAccess
```

For production, use a more restrictive policy. See governance module for examples.

### 4. Clone the Repository

```bash
# Clone imladris-platform
git clone https://github.com/yourorg/imladris-platform.git
cd imladris-platform

# Verify structure
tree -L 2  # or: find . -type d -maxdepth 2
```

---

## Deployment Steps

### Step 1: Initialize Terraform

```bash
cd live/prod

# Download required providers and modules
terraform init

# You should see:
# Terraform has been successfully configured!
# - backend configuration (local or S3)
# - required providers initialized
# - modules downloaded
```

### Step 2: Review and Validate Configuration

```bash
# Validate Terraform syntax
terraform validate

# Format check (should show no changes needed)
terraform fmt -check -recursive

# Review the deployment configuration
cat variables.tf | grep "default ="
```

### Step 3: Plan the Deployment

```bash
# Create an execution plan
terraform plan -out=tfplan

# This will show:
# - 1x VPC with subnets
# - 3x NAT Gateways
# - 1x VPC Lattice Service Network
# - AWS Config setup
# - EventBridge rule
# - 1x EKS cluster with Fargate profiles
# - KMS encryption keys
# - OIDC provider for IRSA
# Total: ~50-60 resources

# Save the plan for reproducibility
```

### Step 4: Review the Plan Output

```bash
# Show only resource additions (not unchanged resources)
terraform plan -out=tfplan | grep -E "^\+" | head -20

# Check estimated cost (optional)
# Install infracost: https://www.infracost.io/
infracost breakdown --path tfplan
```

### Step 5: Apply the Configuration

```bash
# Apply the plan (creates all resources)
terraform apply tfplan

# Watch the deployment progress (typically 15-30 minutes)
# Key milestones:
# 1. VPC creation (2-3 minutes)
# 2. NAT Gateways (5 minutes)
# 3. EKS cluster creation (10-15 minutes)
# 4. Fargate profiles (3-5 minutes)
# 5. Addons deployment (5 minutes)

# You should see:
# "Apply complete! Resources added: X"
```

### Step 6: Capture Terraform Outputs

```bash
# Display all outputs
terraform output

# Save outputs to a file for reference
terraform output > deployment-outputs.txt

# Get specific outputs for common tasks
export CLUSTER_NAME=$(terraform output -raw eks_cluster_id)
export REGION=$(aws ec2 describe-availability-zones --query 'AvailabilityZones[0].RegionName' --output text)
echo "Cluster: $CLUSTER_NAME in region $REGION"
```

---

## Post-Deployment Validation

### 1. Verify VPC and Networking

```bash
# List VPCs
aws ec2 describe-vpcs --filters "Name=tag:Project,Values=imladris" \
  --query 'Vpcs[*].[VpcId,CidrBlock]' --output table

# List subnets
aws ec2 describe-subnets --filters "Name=tag:Project,Values=imladris" \
  --query 'Subnets[*].[SubnetId,AvailabilityZone,CidrBlock]' --output table

# Verify NAT Gateways
aws ec2 describe-nat-gateways --filters "Name=tag:Project,Values=imladris" \
  --output table

# Check VPC Lattice Service Network
aws ec2 describe-vpc-lattice-service-networks \
  --region us-east-1 --output table
```

### 2. Verify EKS Cluster

```bash
# Get cluster details
aws eks describe-cluster --name imladris-eks-prod \
  --query 'cluster.[status,version,endpoint]' --output table

# Configure kubectl
aws eks update-kubeconfig --region us-east-1 --name imladris-eks-prod

# Test kubectl access
kubectl cluster-info
kubectl get nodes

# Check Fargate pod execution
kubectl get pods -A
kubectl get pods -n kube-system -o wide
```

### 3. Verify Control Plane Logging

```bash
# List CloudWatch log groups
aws logs describe-log-groups --query 'logGroups[?contains(logGroupName, `imladris`)].[logGroupName]' \
  --output table

# View recent logs
CLUSTER_NAME=$(terraform output -raw eks_cluster_id)
aws logs tail /aws/eks/$CLUSTER_NAME/cluster --since 5m

# Check log group retention
aws logs describe-log-groups --query 'logGroups[*].[logGroupName,retentionInDays]' \
  --output table
```

### 4. Verify Security & Encryption

```bash
# Check EKS secret encryption
aws eks describe-cluster --name imladris-eks-prod \
  --query 'cluster.encryption' --output table

# List KMS keys
aws kms list-keys --output table

# Verify security groups
aws ec2 describe-security-groups --filters "Name=tag:Project,Values=imladris" \
  --query 'SecurityGroups[*].[GroupId,GroupName,VpcId]' --output table
```

### 5. Verify AWS Config and Governance

```bash
# Check Config recorder status
aws configservice describe-configuration-recorder-status \
  --output table

# View Config rules
aws configservice describe-config-rules \
  --filters 'Name=rule-name,Values=imladris*' \
  --output table

# Check compliance status
aws configservice describe-compliance-by-config-rule \
  --output table

# List EventBridge rules
aws events list-rules \
  --name-prefix imladris \
  --output table
```

### 6. Test Fargate Pod Deployment

```bash
# Deploy a test application
kubectl apply -f - <<EOF
apiVersion: v1
kind: Pod
metadata:
  name: test-pod
  namespace: default
spec:
  containers:
  - name: test
    image: nginx:latest
    resources:
      requests:
        memory: "128Mi"
        cpu: "100m"
      limits:
        memory: "256Mi"
        cpu: "250m"
  restartPolicy: Never
EOF

# Wait for pod to be ready
kubectl wait --for=condition=ready pod/test-pod --timeout=300s

# Check pod status
kubectl get pod test-pod -o wide

# View pod logs
kubectl logs test-pod

# Clean up
kubectl delete pod test-pod
```

### 7. Verify IRSA (IAM Roles for Service Accounts)

```bash
# Check OIDC provider was created
aws iam list-open-id-connect-providers

# Create a test service account with IAM role
CLUSTER_NAME="imladris-eks-prod"
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
OIDC_ID=$(aws eks describe-cluster --name $CLUSTER_NAME --query 'cluster.identity.oidc.issuer' --output text | rev | cut -d'/' -f1 | rev)

# Create IAM role for testing
aws iam create-role \
  --role-name test-irsa-role \
  --assume-role-policy-document '{
    "Version": "2012-10-17",
    "Statement": [{
      "Effect": "Allow",
      "Principal": {
        "Federated": "arn:aws:iam::'$ACCOUNT_ID':oidc-provider/oidc.eks.us-east-1.amazonaws.com/id/'$OIDC_ID'"
      },
      "Action": "sts:AssumeRoleWithWebIdentity",
      "Condition": {
        "StringEquals": {
          "oidc.eks.us-east-1.amazonaws.com/id/'$OIDC_ID':sub": "system:serviceaccount:default:test-sa"
        }
      }
    }]
  }'

# Create service account with annotation
kubectl create serviceaccount test-sa
kubectl annotate serviceaccount test-sa \
  eks.amazonaws.com/role-arn=arn:aws:iam::$ACCOUNT_ID:role/test-irsa-role

# Clean up
aws iam delete-role --role-name test-irsa-role
kubectl delete serviceaccount test-sa
```

---

## Troubleshooting

### Issue: Terraform Init Fails

**Error**: `Error reading default region from environment`

**Solution**:
```bash
# Set AWS region explicitly
export AWS_DEFAULT_REGION=us-east-1
terraform init

# Or specify in provider
# aws_region = "us-east-1"
```

### Issue: EKS Cluster Stuck in "CREATING"

**Solution**:
```bash
# Check for IAM or VPC issues
aws eks describe-cluster --name imladris-eks-prod --query 'cluster.status'

# View detailed error
aws cloudtrail lookup-events --event-name CreateCluster

# Check VPC and subnet configuration
aws ec2 describe-subnets --subnet-ids $(terraform output -raw private_subnet_ids)
```

### Issue: Fargate Pods Not Scheduling

**Error**: Pods remain in "Pending" state

**Solution**:
```bash
# Check Fargate profile status
aws eks list-fargate-profiles --cluster-name imladris-eks-prod

# Review pod events
kubectl describe pod <pod-name>

# Check if labels match Fargate profile selector
kubectl get pods --show-labels

# Verify memory/CPU requests are within Fargate limits
# Fargate vCPU options: 0.25, 0.5, 1, 2, 4 vCPU
# Memory: 512 MB to 30 GB
```

### Issue: Config Rule Not Detecting Non-Compliance

**Solution**:
```bash
# Re-run Config rule evaluation
aws configservice start-config-rules-evaluation \
  --config-rule-names imladris-restricted-common-ports-prod

# Check rule execution status
aws configservice describe-config-rule-evaluation-status \
  --config-rule-names imladris-restricted-common-ports-prod

# Verify Config recorder is running
aws configservice describe-configuration-recorder-status
```

### Issue: EventBridge Not Triggering Remediation

**Solution**:
```bash
# Check EventBridge rule has targets
aws events list-targets-by-rule \
  --rule imladris-config-compliance-change-prod

# Monitor EventBridge rule metrics
aws cloudwatch get-metric-statistics \
  --namespace AWS/Events \
  --metric-name Invocations \
  --start-time 2024-01-22T00:00:00Z \
  --end-time 2024-01-23T00:00:00Z \
  --period 300 \
  --statistics Sum

# Check for DLQ messages (failed remediation)
QUEUE_URL=$(terraform output -raw remediation_dlq_url)
aws sqs receive-message --queue-url $QUEUE_URL
```

### Issue: kubectl Access Denied

**Error**: `error: You must be logged in to the server (Unauthorized)`

**Solution**:
```bash
# Re-configure kubeconfig
aws eks update-kubeconfig --region us-east-1 --name imladris-eks-prod --force

# Verify IAM user has access
aws sts get-caller-identity

# Check kubeconfig file
cat ~/.kube/config | grep -A 5 imladris

# Test with AWS CLI authentication
aws eks get-token --cluster-name imladris-eks-prod
```

---

## Cost & Cleanup

### Cost Estimation

```bash
# Estimate costs with Infracost (if installed)
cd live/prod
infracost breakdown --path .

# Manual estimation for production setup:
# - VPC: $0
# - NAT Gateways (3): ~$45/month
# - EKS Control Plane: $73/month
# - EKS Addons: ~$10/month
# - CloudWatch Logs: $10-20/month
# - AWS Config: ~$5/month
# - EventBridge: <$1/month
# - KMS: ~$1/month
# - Fargate workloads: ~$0.06/vCPU-hour + $0.01/GB-hour
# TOTAL (baseline): ~$150/month

# Monitor actual usage
aws ce get-cost-and-usage \
  --time-period Start=2024-01-01,End=2024-01-31 \
  --granularity MONTHLY \
  --metrics "UnblendedCost" \
  --group-by Type=DIMENSION,Key=SERVICE
```

### Clean Up Resources

```bash
# WARNING: This destroys all resources!

cd live/prod

# Plan destruction
terraform plan -destroy -out=tfplan-destroy

# Review what will be deleted
terraform show tfplan-destroy | grep -E "^\-"

# Apply destruction
terraform apply tfplan-destroy

# Verify cleanup
aws ec2 describe-vpcs --filters "Name=tag:Project,Values=imladris" \
  --query 'Vpcs' --output table

# Remove local state (optional)
rm -rf .terraform terraform.tfstate*
```

---

## Next Steps

After successful deployment:

1. **Deploy Applications**: Use kubectl to deploy your workloads
2. **Set Up Monitoring**: Configure CloudWatch alarms and dashboards
3. **Enable GuardDuty**: Threat detection for EKS
4. **Configure Network Policies**: Restrict pod-to-pod communication
5. **Set Up Ingress**: Deploy ingress controller for external access
6. **Implement RBAC**: Define role-based access control policies
7. **Backup Strategy**: Plan for cluster backup and disaster recovery
8. **Compliance**: Set up audit logging and compliance monitoring

---

## Support

For issues or questions:

1. Check the [Troubleshooting](#troubleshooting) section above
2. Review module-specific READMEs in `modules/*/`
3. Check the main [README.md](../README.md)
4. Open a GitHub issue with details

---

**Last Updated**: January 2026  
**Terraform Version**: 1.7.0  
**AWS Provider**: 5.0+
