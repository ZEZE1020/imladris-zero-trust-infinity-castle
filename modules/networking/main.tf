##############################################################################
# Networking Module
# Creates a secure, zero-trust VPC with Lattice networking
##############################################################################

module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 5.0"

  name = "${var.project_name}-vpc-${var.env}"
  cidr = var.vpc_cidr

  azs              = var.availability_zones
  public_subnets   = var.public_subnet_cidrs
  private_subnets  = var.private_subnet_cidrs
  database_subnets = var.isolated_subnet_cidrs

  # Public subnets: NAT Gateway and Load Balancer endpoints
  map_public_ip_on_launch = false

  # Private subnet tags for EKS
  private_subnet_tags = {
    "kubernetes.io/role/internal-elb" = "1"
    "karpenter.sh/discovery"          = "${var.project_name}-${var.env}"
  }

  # Isolated subnet tags for databases (no internet route)
  database_subnet_tags = {
    "Type" = "Isolated"
  }

  # NAT Gateway configuration
  enable_nat_gateway     = var.enable_nat_gateway
  single_nat_gateway     = var.single_nat_gateway
  one_nat_gateway_per_az = !var.single_nat_gateway

  # DNS configuration
  enable_dns_hostnames = var.enable_dns_hostnames
  enable_dns_support   = var.enable_dns_support

  # VPN Gateway (disabled for zero-trust)
  enable_vpn_gateway = var.enable_vpn_gateway

  # Flow logs for security audit (optional, can be enabled)
  enable_flow_log                      = false
  create_flow_log_cloudwatch_iam_role  = false
  create_flow_log_cloudwatch_log_group = false

  tags = local.common_tags
}

##############################################################################
# VPC Lattice Service Network
# Zero-trust networking with built-in security and service discovery
##############################################################################

resource "aws_vpclattice_service_network" "imladris" {
  count = var.enable_vpc_lattice ? 1 : 0

  name      = "${var.project_name}-network-${var.env}"
  auth_type = "AWS_IAM"

  tags = merge(
    local.common_tags,
    {
      "Name" = "${var.project_name}-service-network-${var.env}"
    }
  )
}

# Service Network Auth Policy (IAM-based access control)
data "aws_iam_policy_document" "lattice_auth" {
  statement {
    effect = "Allow"
    principals {
      type        = "AWS"
      identifiers = ["*"]
    }
    actions   = ["lattice-svcs:*"]
    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "aws:PrincipalAccount"
      values   = [data.aws_caller_identity.current.account_id]
    }
  }
}

##############################################################################
# VPC Lattice Association
# Associate the VPC with the Lattice Service Network for zero-trust access
##############################################################################

resource "aws_vpclattice_service_network_vpc_association" "imladris" {
  count = var.enable_vpc_lattice ? 1 : 0

  service_network_identifier = aws_vpclattice_service_network.imladris[0].id
  vpc_identifier             = module.vpc.vpc_id

  security_group_ids = [aws_security_group.lattice.id]

  tags = merge(
    local.common_tags,
    {
      "Name" = "${var.project_name}-lattice-vpc-assoc-${var.env}"
    }
  )
}

##############################################################################
# VPC Lattice Security Group
# Controls ingress/egress for Lattice traffic
##############################################################################

resource "aws_security_group" "lattice" {
  name        = "${var.project_name}-lattice-sg-${var.env}"
  description = "Security group for VPC Lattice service network association"
  vpc_id      = module.vpc.vpc_id

  ingress {
    from_port   = 0
    to_port     = 65535
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
    description = "Allow all TCP from VPC CIDR for Lattice"
  }

  ingress {
    from_port   = 0
    to_port     = 65535
    protocol    = "udp"
    cidr_blocks = [var.vpc_cidr]
    description = "Allow all UDP from VPC CIDR for Lattice"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow all outbound traffic"
  }

  tags = merge(
    local.common_tags,
    {
      "Name" = "${var.project_name}-lattice-sg-${var.env}"
    }
  )

  lifecycle {
    create_before_destroy = true
  }
}

##############################################################################
# EKS Security Group
# Controls ingress/egress for EKS workloads
##############################################################################

resource "aws_security_group" "eks" {
  name        = "${var.project_name}-eks-sg-${var.env}"
  description = "Security group for EKS workloads"
  vpc_id      = module.vpc.vpc_id

  ingress {
    from_port   = 0
    to_port     = 65535
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
    description = "Allow all TCP within VPC for pod-to-pod communication"
  }

  ingress {
    from_port   = 0
    to_port     = 65535
    protocol    = "udp"
    cidr_blocks = [var.vpc_cidr]
    description = "Allow all UDP within VPC for DNS and pod communication"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow all outbound traffic"
  }

  tags = merge(
    local.common_tags,
    {
      "Name" = "${var.project_name}-eks-sg-${var.env}"
    }
  )

  lifecycle {
    create_before_destroy = true
  }
}

##############################################################################
# Data Sources
##############################################################################

data "aws_caller_identity" "current" {}

data "aws_availability_zones" "available" {
  state = "available"
}
