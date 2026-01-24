output "vpc_id" {
  description = "The ID of the VPC"
  value       = module.vpc.vpc_id
}

output "vpc_arn" {
  description = "The ARN of the VPC"
  value       = "arn:aws:ec2:${data.aws_caller_identity.current.id}:vpc/${module.vpc.vpc_id}"
}

output "vpc_cidr_block" {
  description = "The CIDR block of the VPC"
  value       = module.vpc.vpc_cidr_block
}

output "private_subnet_ids" {
  description = "List of IDs of private subnets (for EKS workloads)"
  value       = module.vpc.private_subnets
}

output "private_subnet_cidrs" {
  description = "List of CIDR blocks of private subnets"
  value       = module.vpc.private_subnets_cidr_blocks
}

output "public_subnet_ids" {
  description = "List of IDs of public subnets (for NAT/ALB)"
  value       = module.vpc.public_subnets
}

output "public_subnet_cidrs" {
  description = "List of CIDR blocks of public subnets"
  value       = module.vpc.public_subnets_cidr_blocks
}

output "isolated_subnet_ids" {
  description = "List of IDs of isolated subnets (for RDS)"
  value       = module.vpc.database_subnets
}

output "isolated_subnet_cidrs" {
  description = "List of CIDR blocks of isolated subnets"
  value       = module.vpc.database_subnets_cidr_blocks
}

output "nat_gateway_ids" {
  description = "List of NAT Gateway IDs"
  value       = module.vpc.natgw_ids
}

output "nat_gateway_public_ips" {
  description = "List of NAT Gateway public IP addresses"
  value       = module.vpc.nat_public_ips
}

output "vpclattice_service_network_id" {
  description = "The ID of the VPC Lattice service network"
  value       = var.enable_vpc_lattice ? aws_vpclattice_service_network.imladris[0].id : null
}

output "vpclattice_service_network_arn" {
  description = "The ARN of the VPC Lattice service network"
  value       = var.enable_vpc_lattice ? aws_vpclattice_service_network.imladris[0].arn : null
}

output "vpclattice_vpc_association_id" {
  description = "The ID of the VPC Lattice VPC association"
  value       = var.enable_vpc_lattice ? aws_vpclattice_service_network_vpc_association.imladris[0].id : null
}

output "lattice_security_group_id" {
  description = "The ID of the Lattice security group"
  value       = aws_security_group.lattice.id
}

output "eks_security_group_id" {
  description = "The ID of the EKS security group"
  value       = aws_security_group.eks.id
}

output "availability_zones" {
  description = "List of availability zones used by the VPC"
  value       = var.availability_zones
}

output "vpc_enable_dns_support" {
  description = "Whether DNS support is enabled in the VPC"
  value       = var.enable_dns_support
}

output "vpc_enable_dns_hostnames" {
  description = "Whether DNS hostnames are enabled in the VPC"
  value       = var.enable_dns_hostnames
}
