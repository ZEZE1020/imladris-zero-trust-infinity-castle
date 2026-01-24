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
  description = "VPC ID for config rule scope"
  type        = string
}

variable "enable_config_rule" {
  description = "Enable AWS Config Rule for SSH (port 22) detection"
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
  validation {
    condition     = var.remediation_retry_attempts > 0 && var.remediation_retry_attempts <= 30
    error_message = "Retry attempts must be between 1 and 30"
  }
}

variable "remediation_retry_seconds" {
  description = "Seconds between SSM automation retry attempts"
  type        = number
  default     = 300
  validation {
    condition     = var.remediation_retry_seconds > 0 && var.remediation_retry_seconds <= 3600
    error_message = "Retry seconds must be between 1 and 3600"
  }
}

variable "ssm_automation_document_arn" {
  description = "ARN of the SSM Automation document for security group remediation"
  type        = string
  default     = null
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
