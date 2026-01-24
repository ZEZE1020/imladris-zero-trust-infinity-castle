##############################################################################
# Root Module: Production Environment
# Instantiation of all modules for imladris-platform
##############################################################################

module "networking" {
  source = "../../modules/networking"

  env          = var.env
  project_name = var.project_name

  vpc_cidr              = var.vpc_cidr
  public_subnet_cidrs   = var.public_subnet_cidrs
  private_subnet_cidrs  = var.private_subnet_cidrs
  isolated_subnet_cidrs = var.isolated_subnet_cidrs
  availability_zones    = var.availability_zones

  enable_nat_gateway = var.enable_nat_gateway
  single_nat_gateway = var.single_nat_gateway
  enable_vpc_lattice = var.enable_vpc_lattice

  cost_center = var.cost_center
  owner       = var.owner
}

module "governance" {
  source = "../../modules/governance"

  env          = var.env
  project_name = var.project_name
  vpc_id       = module.networking.vpc_id

  enable_config_rule         = var.enable_config_rule
  remediation_enabled        = var.remediation_enabled
  remediation_retry_attempts = var.remediation_retry_attempts
  remediation_retry_seconds  = var.remediation_retry_seconds

  cost_center = var.cost_center
  owner       = var.owner

  depends_on = [module.networking]
}

module "compute" {
  source = "../../modules/compute"

  env          = var.env
  project_name = var.project_name
  vpc_id       = module.networking.vpc_id
  subnet_ids   = module.networking.private_subnet_ids

  cluster_version = var.cluster_version

  enable_cluster_logging           = var.enable_cluster_logging
  cluster_log_retention_days       = var.cluster_log_retention_days
  api_endpoint_private_access      = var.api_endpoint_private_access
  api_endpoint_public_access       = var.api_endpoint_public_access
  api_endpoint_public_access_cidrs = var.api_endpoint_public_access_cidrs

  enable_irsa             = var.enable_irsa
  enable_pod_identity     = var.enable_pod_identity
  enable_vpc_cni_addon    = var.enable_vpc_cni_addon
  enable_coredns_addon    = var.enable_coredns_addon
  enable_kube_proxy_addon = var.enable_kube_proxy_addon
  enable_ebs_csi_addon    = var.enable_ebs_csi_addon

  cost_center = var.cost_center
  owner       = var.owner

  depends_on = [module.governance]
}
