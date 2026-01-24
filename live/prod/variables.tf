##############################################################################
# Variables for Production Environment
##############################################################################

variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "env" {
  description = "Environment name"
  type        = string
  default     = "prod"
}

variable "project_name" {
  description = "Project name for resource naming"
  type        = string
  default     = "imladris"
}

##############################################################################
# Networking Variables
##############################################################################

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for private subnets (EKS workloads)"
  type        = list(string)
  default     = ["10.0.11.0/24", "10.0.12.0/24", "10.0.13.0/24"]
}

variable "isolated_subnet_cidrs" {
  description = "CIDR blocks for isolated subnets (RDS)"
  type        = list(string)
  default     = ["10.0.21.0/24", "10.0.22.0/24", "10.0.23.0/24"]
}

variable "availability_zones" {
  description = "Availability zones for the VPC"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b", "us-east-1c"]
}

variable "enable_nat_gateway" {
  description = "Enable NAT Gateway for private subnets"
  type        = bool
  default     = true
}

variable "single_nat_gateway" {
  description = "Use single NAT Gateway for all AZs (cost optimization)"
  type        = bool
  default     = false
}

variable "enable_vpc_lattice" {
  description = "Enable VPC Lattice for zero-trust networking"
  type        = bool
  default     = true
}

##############################################################################
# Governance Variables
##############################################################################

variable "enable_config_rule" {
  description = "Enable AWS Config rule for SSH detection"
  type        = bool
  default     = true
}

variable "remediation_enabled" {
  description = "Enable automatic remediation for non-compliant resources"
  type        = bool
  default     = true
}

variable "remediation_retry_attempts" {
  description = "Number of retry attempts for SSM automation"
  type        = number
  default     = 5
}

variable "remediation_retry_seconds" {
  description = "Seconds between SSM automation retry attempts"
  type        = number
  default     = 300
}

##############################################################################
# Compute Variables
##############################################################################

variable "cluster_version" {
  description = "Kubernetes version for EKS cluster"
  type        = string
  default     = "1.32"
}

variable "enable_cluster_logging" {
  description = "Enable EKS control plane logging"
  type        = bool
  default     = true
}

variable "cluster_log_retention_days" {
  description = "CloudWatch log retention for EKS logs"
  type        = number
  default     = 30
}

variable "api_endpoint_private_access" {
  description = "Enable private API endpoint for EKS"
  type        = bool
  default     = true
}

variable "api_endpoint_public_access" {
  description = "Enable public API endpoint for EKS"
  type        = bool
  default     = true
}

variable "api_endpoint_public_access_cidrs" {
  description = "CIDRs allowed to access public API endpoint"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "enable_irsa" {
  description = "Enable IAM Roles for Service Accounts"
  type        = bool
  default     = true
}

variable "enable_pod_identity" {
  description = "Enable EKS Pod Identity"
  type        = bool
  default     = true
}

variable "enable_vpc_cni_addon" {
  description = "Enable VPC CNI addon"
  type        = bool
  default     = true
}

variable "enable_coredns_addon" {
  description = "Enable CoreDNS addon"
  type        = bool
  default     = true
}

variable "enable_kube_proxy_addon" {
  description = "Enable kube-proxy addon"
  type        = bool
  default     = true
}

variable "enable_ebs_csi_addon" {
  description = "Enable EBS CSI driver addon"
  type        = bool
  default     = false
}

##############################################################################
# Tagging Variables
##############################################################################

variable "cost_center" {
  description = "Cost center for billing allocation"
  type        = string
  default     = "fintech-infrastructure"
}

variable "owner" {
  description = "Owner for resource accountability"
  type        = string
  default     = "platform-engineering"
}
