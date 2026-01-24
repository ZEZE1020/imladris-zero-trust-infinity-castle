output "cluster_id" {
  description = "The ID/name of the EKS cluster"
  value       = module.eks.cluster_id
}

output "cluster_arn" {
  description = "The Amazon Resource Name (ARN) of the cluster"
  value       = module.eks.cluster_arn
}

output "cluster_version" {
  description = "The Kubernetes server version for the cluster"
  value       = module.eks.cluster_version
}

output "cluster_platform_version" {
  description = "The platform version for the cluster"
  value       = module.eks.cluster_platform_version
}

output "cluster_endpoint" {
  description = "Endpoint for the EKS cluster API server"
  value       = module.eks.cluster_endpoint
}

output "cluster_security_group_id" {
  description = "The security group ID attached to the EKS cluster"
  value       = module.eks.cluster_security_group_id
}

output "node_security_group_id" {
  description = "The security group ID of the node group"
  value       = module.eks.node_security_group_id
}

output "cluster_oidc_issuer_url" {
  description = "The URL on the EKS cluster OIDC Issuer"
  value       = module.eks.cluster_oidc_issuer_url
}

output "oidc_provider_arn" {
  description = "ARN of the OIDC Provider for IRSA"
  value       = aws_iam_openid_connect_provider.eks.arn
}

output "fargate_profile_ids" {
  description = "Map of Fargate profile IDs"
  value = {
    for k, v in module.eks.fargate_profiles : k => v.id
  }
}

output "fargate_profile_arns" {
  description = "Map of Fargate profile ARNs"
  value = {
    for k, v in module.eks.fargate_profiles : k => v.arn
  }
}

output "cluster_addon_versions" {
  description = "Map of addon names to their installed versions"
  value = {
    for name, addon in module.eks.cluster_addons : name => addon.addon_version
  }
}

output "cluster_status" {
  description = "Status of the EKS cluster"
  value       = module.eks.cluster_status
}

output "cloudwatch_log_group_name" {
  description = "Name of the CloudWatch log group for EKS control plane logs"
  value       = var.enable_cluster_logging ? aws_cloudwatch_log_group.eks_cluster[0].name : null
}

output "cloudwatch_log_group_arn" {
  description = "ARN of the CloudWatch log group for EKS control plane logs"
  value       = var.enable_cluster_logging ? aws_cloudwatch_log_group.eks_cluster[0].arn : null
}

output "kms_key_cluster_arn" {
  description = "ARN of the KMS key for EKS cluster encryption"
  value       = aws_kms_key.eks_cluster.arn
}

output "kms_key_logs_arn" {
  description = "ARN of the KMS key for EKS logs encryption"
  value       = aws_kms_key.eks_logs.arn
}

output "configure_kubectl" {
  description = "Command to configure kubectl"
  value       = "aws eks update-kubeconfig --region ${data.aws_region.current.name} --name ${module.eks.cluster_id}"
}
