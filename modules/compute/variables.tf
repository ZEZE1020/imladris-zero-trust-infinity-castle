variable "env" {
  description = "Environment name (e.g., prod, staging, dev)"
  type        = string
  validation {
    condition     = contains(["prod", "staging", "dev"], var.env)
    error_message = "Environment must be one of: prod, staging, dev"
  }
}

variable "project_name" {
  description = "Project name used for resource naming and tagging"
  type        = string
  default     = "imladris"
  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.project_name))
    error_message = "Project name must contain only lowercase letters, numbers, and hyphens."
  }
}

variable "vpc_id" {
  description = "VPC ID where EKS cluster will be deployed"
  type        = string
}

variable "subnet_ids" {
  description = "Private subnet IDs for EKS cluster and Fargate nodes"
  type        = list(string)
  validation {
    condition     = length(var.subnet_ids) >= 2
    error_message = "At least 2 subnets required for high availability"
  }
}

variable "cluster_version" {
  description = "Kubernetes version to use for the EKS cluster"
  type        = string
  default     = "1.32"
  validation {
    condition     = can(regex("^1\\.(2[8-9]|[3-9][0-9])$", var.cluster_version))
    error_message = "Kubernetes version must be 1.28 or later"
  }
}

variable "enable_cluster_autoscaling" {
  description = "Enable cluster autoscaling for Fargate capacity"
  type        = bool
  default     = true
}

variable "enable_cluster_logging" {
  description = "Enable EKS control plane logging"
  type        = bool
  default     = true
}

variable "cluster_log_retention_days" {
  description = "CloudWatch log retention for EKS control plane logs"
  type        = number
  default     = 30
  validation {
    condition     = var.cluster_log_retention_days > 0
    error_message = "Log retention must be greater than 0"
  }
}

variable "api_endpoint_private_access" {
  description = "Enable private endpoint for Kubernetes API server"
  type        = bool
  default     = true
}

variable "api_endpoint_public_access" {
  description = "Enable public endpoint for Kubernetes API server"
  type        = bool
  default     = true
}

variable "api_endpoint_public_access_cidrs" {
  description = "List of CIDR blocks that can access the public API endpoint (leave empty for 0.0.0.0/0)"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "enable_irsa" {
  description = "Enable IAM Roles for Service Accounts (IRSA)"
  type        = bool
  default     = true
}

variable "enable_pod_identity" {
  description = "Enable EKS Pod Identity for workload authentication"
  type        = bool
  default     = true
}

variable "fargate_profile_namespace" {
  description = "Kubernetes namespace for Fargate pods"
  type        = string
  default     = "default"
  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.fargate_profile_namespace))
    error_message = "Namespace must contain only lowercase letters, numbers, and hyphens"
  }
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
  description = "Enable EBS CSI driver addon for persistent volumes"
  type        = bool
  default     = false
}

variable "cost_center" {
  description = "Cost center tag for billing allocation"
  type        = string
}

variable "owner" {
  description = "Owner tag for resource accountability"
  type        = string
}

variable "additional_tags" {
  description = "Additional tags to apply to all resources"
  type        = map(string)
  default     = {}
}

locals {
  common_tags = merge(
    {
      "Environment" = var.env
      "Project"     = var.project_name
      "CostCenter"  = var.cost_center
      "Owner"       = var.owner
      "ManagedBy"   = "Terraform"
      "CreatedDate" = timestamp()
    },
    var.additional_tags
  )
}
