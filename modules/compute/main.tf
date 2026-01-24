##############################################################################
# Compute Module
# EKS Fargate cluster for container workloads
##############################################################################

module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 20.0"

  cluster_name      = "${var.project_name}-eks-${var.env}"
  cluster_version   = var.cluster_version
  cluster_ip_family = "ipv4"

  # Networking
  vpc_id     = var.vpc_id
  subnet_ids = var.subnet_ids

  # API Server Endpoints
  cluster_endpoint_private_access      = var.api_endpoint_private_access
  cluster_endpoint_public_access       = var.api_endpoint_public_access
  cluster_endpoint_public_access_cidrs = var.api_endpoint_public_access_cidrs

  # Enable IRSA and Pod Identity
  enable_irsa = var.enable_irsa

  # Cluster Logging
  cluster_enabled_log_types = var.enable_cluster_logging ? [
    "api",
    "audit",
    "authenticator",
    "controllerManager",
    "scheduler"
  ] : []

  cloudwatch_log_group_retention_in_days = var.cluster_log_retention_days
  cloudwatch_log_group_kms_key_id        = aws_kms_key.eks_logs.arn

  # Security Group Configuration
  create_cluster_security_group = true
  create_node_security_group    = true

  cluster_security_group_additional_rules = {
    ingress_nodes_ephemeral_ports_tcp = {
      description                = "Nodes on ephemeral ports"
      protocol                   = "tcp"
      from_port                  = 1025
      to_port                    = 65535
      type                       = "ingress"
      source_node_security_group = true
    }
    ingress_cluster_security_group = {
      description                   = "Cluster security group"
      protocol                      = "tcp"
      from_port                     = 443
      to_port                       = 443
      type                          = "ingress"
      source_cluster_security_group = true
    }
  }

  # Cluster Encryption
  cluster_encryption_config = {
    provider_key_arn = aws_kms_key.eks_cluster.arn
    resources        = ["secrets"]
  }

  # EKS Managed Node Groups (disabled - Fargate only)
  eks_managed_node_groups = {}

  # Fargate Profiles
  fargate_profiles = {
    default = {
      name      = "${var.project_name}-default-${var.env}"
      namespace = var.fargate_profile_namespace
      labels = {
        Environment = var.env
        Project     = var.project_name
        Workload    = "default"
      }
    }
    system = {
      name      = "${var.project_name}-system-${var.env}"
      namespace = "kube-system"
      labels = {
        Environment = var.env
        Project     = var.project_name
        Workload    = "system"
      }
    }
  }

  # Addons
  cluster_addons = {
    vpc-cni = var.enable_vpc_cni_addon ? {
      most_recent = true
      configuration_values = jsonencode({
        env = {
          WARM_IP_TARGET                    = "2"
          MINIMUM_IP_TARGET                 = "10"
          WARM_PREFIX_TARGET                = "0"
          POD_SECURITY_GROUP_ENFORCING_MODE = "standard"
        }
        nodeSelector = {
          "kubernetes.io/os" = "linux"
        }
      })
    } : null

    coredns = var.enable_coredns_addon ? {
      most_recent = true
      configuration_values = jsonencode({
        computeType = "Fargate"
        resources = {
          limits = {
            cpu    = "100m"
            memory = "150Mi"
          }
          requests = {
            cpu    = "100m"
            memory = "150Mi"
          }
        }
        nodeSelector = {
          "kubernetes.io/os" = "linux"
        }
      })
    } : null

    kube-proxy = var.enable_kube_proxy_addon ? {
      most_recent = true
    } : null

    ebs-csi-driver = var.enable_ebs_csi_addon ? {
      most_recent = true
      service_account = {
        create           = true
        name             = "ebs-csi-controller-sa"
        namespace        = "kube-system"
        role_name_prefix = "${var.project_name}-ebs-csi-"
        role_policy_arns = {
          policy = "arn:aws:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy"
        }
      }
    } : null
  }

  tags = local.common_tags
}

##############################################################################
# KMS Keys for Encryption
##############################################################################

resource "aws_kms_key" "eks_cluster" {
  description             = "KMS key for EKS cluster secret encryption"
  deletion_window_in_days = 10
  enable_key_rotation     = true

  tags = merge(
    local.common_tags,
    {
      "Name" = "${var.project_name}-eks-cluster-key-${var.env}"
    }
  )
}

resource "aws_kms_alias" "eks_cluster" {
  name          = "alias/${var.project_name}-eks-cluster-${var.env}"
  target_key_id = aws_kms_key.eks_cluster.key_id
}

resource "aws_kms_key" "eks_logs" {
  description             = "KMS key for EKS control plane logs"
  deletion_window_in_days = 10
  enable_key_rotation     = true

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "Enable IAM policies"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
        }
        Action   = "kms:*"
        Resource = "*"
      },
      {
        Sid    = "Allow CloudWatch Logs"
        Effect = "Allow"
        Principal = {
          Service = "logs.${data.aws_region.current.name}.amazonaws.com"
        }
        Action = [
          "kms:Encrypt",
          "kms:Decrypt",
          "kms:ReEncrypt*",
          "kms:GenerateDataKey*",
          "kms:CreateGrant",
          "kms:DescribeKey"
        ]
        Resource = "*"
        Condition = {
          ArnLike = {
            "kms:EncryptionContext:aws:logs:arn" = "arn:aws:logs:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:*"
          }
        }
      }
    ]
  })

  tags = merge(
    local.common_tags,
    {
      "Name" = "${var.project_name}-eks-logs-key-${var.env}"
    }
  )
}

resource "aws_kms_alias" "eks_logs" {
  name          = "alias/${var.project_name}-eks-logs-${var.env}"
  target_key_id = aws_kms_key.eks_logs.key_id
}

##############################################################################
# OIDC Provider for IRSA
##############################################################################

resource "aws_iam_openid_connect_provider" "eks" {
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = [data.tls_certificate.cluster.certificates[0].sha1_fingerprint]
  url             = module.eks.cluster_oidc_issuer_url

  tags = merge(
    local.common_tags,
    {
      "Name" = "${var.project_name}-eks-oidc-${var.env}"
    }
  )
}

data "tls_certificate" "cluster" {
  url = module.eks.cluster_oidc_issuer_url
}

##############################################################################
# CloudWatch Log Group for EKS Control Plane
##############################################################################

resource "aws_cloudwatch_log_group" "eks_cluster" {
  count = var.enable_cluster_logging ? 1 : 0

  name              = "/aws/eks/${var.project_name}-${var.env}/cluster"
  retention_in_days = var.cluster_log_retention_days
  kms_key_id        = aws_kms_key.eks_logs.arn

  tags = merge(
    local.common_tags,
    {
      "Name" = "${var.project_name}-eks-logs-${var.env}"
    }
  )
}

##############################################################################
# Data Sources
##############################################################################

data "aws_caller_identity" "current" {}

data "aws_region" "current" {}
