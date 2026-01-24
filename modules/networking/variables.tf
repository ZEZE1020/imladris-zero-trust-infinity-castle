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

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0))
    error_message = "vpc_cidr must be a valid CIDR block"
  }
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets (NAT, ALB)"
  type        = list(string)
  validation {
    condition = alltrue([
      for cidr in var.public_subnet_cidrs : can(cidrhost(cidr, 0))
    ])
    error_message = "All public_subnet_cidrs must be valid CIDR blocks"
  }
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for private subnets (EKS workloads)"
  type        = list(string)
  validation {
    condition = alltrue([
      for cidr in var.private_subnet_cidrs : can(cidrhost(cidr, 0))
    ])
    error_message = "All private_subnet_cidrs must be valid CIDR blocks"
  }
}

variable "isolated_subnet_cidrs" {
  description = "CIDR blocks for isolated subnets (RDS, no internet access)"
  type        = list(string)
  validation {
    condition = alltrue([
      for cidr in var.isolated_subnet_cidrs : can(cidrhost(cidr, 0))
    ])
    error_message = "All isolated_subnet_cidrs must be valid CIDR blocks"
  }
}

variable "availability_zones" {
  description = "List of availability zones for subnet distribution"
  type        = list(string)
}

variable "enable_nat_gateway" {
  description = "Enable NAT Gateway for private subnet egress"
  type        = bool
  default     = true
}

variable "single_nat_gateway" {
  description = "Use a single NAT Gateway for all AZs (cost optimization, not HA)"
  type        = bool
  default     = false
}

variable "enable_vpn_gateway" {
  description = "Enable VPN Gateway (not recommended for zero-trust architecture)"
  type        = bool
  default     = false
}

variable "enable_dns_hostnames" {
  description = "Enable DNS hostnames in VPC"
  type        = bool
  default     = true
}

variable "enable_dns_support" {
  description = "Enable DNS support in VPC"
  type        = bool
  default     = true
}

variable "enable_vpc_lattice" {
  description = "Enable VPC Lattice for zero-trust networking"
  type        = bool
  default     = true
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
