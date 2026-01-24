##############################################################################
# Outputs for Production Environment
##############################################################################

output "vpc_id" {
  description = "VPC ID"
  value       = module.networking.vpc_id
}

output "vpc_cidr" {
  description = "VPC CIDR block"
  value       = module.networking.vpc_cidr_block
}

output "private_subnet_ids" {
  description = "Private subnet IDs for EKS workloads"
  value       = module.networking.private_subnet_ids
}

output "public_subnet_ids" {
  description = "Public subnet IDs for NAT/ALB"
  value       = module.networking.public_subnet_ids
}

output "isolated_subnet_ids" {
  description = "Isolated subnet IDs for RDS"
  value       = module.networking.isolated_subnet_ids
}

output "nat_gateway_ids" {
  description = "NAT Gateway IDs"
  value       = module.networking.nat_gateway_ids
}

output "vpclattice_service_network_arn" {
  description = "VPC Lattice service network ARN"
  value       = module.networking.vpclattice_service_network_arn
}

output "eventbridge_rule_arn" {
  description = "EventBridge rule ARN for compliance remediation"
  value       = module.governance.eventbridge_rule_arn
}

output "config_rule_arn" {
  description = "AWS Config rule ARN for SSH detection"
  value       = module.governance.config_rule_arn
}

output "remediation_dlq_arn" {
  description = "SQS dead letter queue ARN for failed remediation"
  value       = module.governance.remediation_dlq_arn
}

output "eks_cluster_id" {
  description = "EKS cluster ID"
  value       = module.compute.cluster_id
}

output "eks_cluster_arn" {
  description = "EKS cluster ARN"
  value       = module.compute.cluster_arn
}

output "eks_cluster_endpoint" {
  description = "EKS cluster API endpoint"
  value       = module.compute.cluster_endpoint
}

output "eks_cluster_version" {
  description = "EKS cluster Kubernetes version"
  value       = module.compute.cluster_version
}

output "eks_oidc_provider_arn" {
  description = "ARN of the OIDC provider for IRSA"
  value       = module.compute.oidc_provider_arn
}

output "fargate_profile_arns" {
  description = "ARNs of Fargate profiles"
  value       = module.compute.fargate_profile_arns
}

output "configure_kubectl" {
  description = "Command to configure kubectl for EKS cluster"
  value       = module.compute.configure_kubectl
}

output "deployment_summary" {
  description = "Summary of the imladris-platform deployment"
  value = {
    vpc_cidr                     = module.networking.vpc_cidr_block
    eks_cluster_name             = module.compute.cluster_id
    eks_cluster_endpoint         = module.compute.cluster_endpoint
    eventbridge_remediation_rule = module.governance.eventbridge_rule_name
    vpc_lattice_enabled          = module.networking.vpclattice_service_network_arn != null ? true : false
    config_compliance_monitoring = module.governance.config_rule_arn != null ? true : false
    auto_remediation_enabled     = module.governance.remediation_enabled
  }
}
