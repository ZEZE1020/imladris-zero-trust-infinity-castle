##############################################################################
# Governance Module
# Automated security compliance and remediation for fintech
##############################################################################

locals {
  ssm_automation_document_arn = var.ssm_automation_document_arn != null ? var.ssm_automation_document_arn : "arn:aws:ssm:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:document/AWS-DisablePublicAccessForSecurityGroup"
}

##############################################################################
# AWS Config Recorder Setup (Prerequisites)
##############################################################################

resource "aws_config_configuration_aggregator" "organization" {
  count = var.enable_config_rule ? 1 : 0
  name  = "${var.project_name}-config-aggregator-${var.env}"

  account_aggregation_source {
    all_accounts = true
    all_regions  = true
  }

  tags = merge(
    local.common_tags,
    {
      "Name" = "${var.project_name}-config-aggregator-${var.env}"
    }
  )
}

resource "aws_config_configuration_recorder" "main" {
  count = var.enable_config_rule ? 1 : 0
  name  = "${var.project_name}-recorder-${var.env}"

  role_arn = aws_iam_role.config_role[0].arn

  recording_group {
    all_supported                 = true
    include_global_resource_types = false

    resource_types = [
      "AWS::EC2::SecurityGroup"
    ]
  }

  depends_on = [aws_iam_role_policy_attachment.config_policy]
}

resource "aws_config_configuration_recorder_status" "main" {
  count = var.enable_config_rule ? 1 : 0

  name       = aws_config_configuration_recorder.main[0].name
  is_enabled = true
  depends_on = [aws_config_delivery_channel.main]
}

resource "aws_config_delivery_channel" "main" {
  count = var.enable_config_rule ? 1 : 0

  name           = "${var.project_name}-delivery-channel-${var.env}"
  s3_bucket_name = aws_s3_bucket.config_bucket[0].id

  depends_on = [aws_config_configuration_recorder.main]
}

##############################################################################
# KMS Keys for Encryption
##############################################################################

resource "aws_kms_key" "config_bucket" {
  count = var.enable_config_rule ? 1 : 0

  description             = "KMS key for AWS Config S3 bucket encryption"
  deletion_window_in_days = 10
  enable_key_rotation     = true

  tags = merge(
    local.common_tags,
    {
      "Name" = "${var.project_name}-config-bucket-key-${var.env}"
    }
  )
}

resource "aws_kms_alias" "config_bucket" {
  count = var.enable_config_rule ? 1 : 0

  name          = "alias/${var.project_name}-config-bucket-${var.env}"
  target_key_id = aws_kms_key.config_bucket[0].key_id
}

resource "aws_kms_key" "cloudwatch_logs" {
  count = var.enable_config_rule && var.remediation_enabled ? 1 : 0

  description             = "KMS key for CloudWatch Logs encryption"
  deletion_window_in_days = 10
  enable_key_rotation     = true

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "Enable IAM User Permissions"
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
      "Name" = "${var.project_name}-cloudwatch-logs-key-${var.env}"
    }
  )
}

resource "aws_kms_alias" "cloudwatch_logs" {
  count = var.enable_config_rule && var.remediation_enabled ? 1 : 0

  name          = "alias/${var.project_name}-cloudwatch-logs-${var.env}"
  target_key_id = aws_kms_key.cloudwatch_logs[0].key_id
}

resource "aws_s3_bucket" "config_bucket" {
  count = var.enable_config_rule ? 1 : 0

  bucket = "${var.project_name}-config-${var.env}-${data.aws_caller_identity.current.account_id}"

  tags = merge(
    local.common_tags,
    {
      "Name" = "${var.project_name}-config-bucket-${var.env}"
    }
  )
}

resource "aws_s3_bucket_versioning" "config_bucket" {
  count = var.enable_config_rule ? 1 : 0

  bucket = aws_s3_bucket.config_bucket[0].id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "config_bucket" {
  count = var.enable_config_rule ? 1 : 0

  bucket = aws_s3_bucket.config_bucket[0].id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.config_bucket[0].arn
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_public_access_block" "config_bucket" {
  count = var.enable_config_rule ? 1 : 0

  bucket = aws_s3_bucket.config_bucket[0].id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

##############################################################################
# AWS Config Rule: Restricted Common Ports (SSH Port 22)
##############################################################################

resource "aws_config_config_rule" "restricted_ssh" {
  count = var.enable_config_rule ? 1 : 0

  name = "${var.project_name}-restricted-common-ports-${var.env}"

  description = "Checks whether security groups allow unrestricted inbound access on port 22 (SSH)"

  source {
    owner             = "AWS"
    source_identifier = "RESTRICTED_INCOMING_TRAFFIC"
  }

  input_parameters = jsonencode({
    blockedPort1 = "22"
  })

  scope {
    compliance_resource_types = ["AWS::EC2::SecurityGroup"]
  }

  tags = merge(
    local.common_tags,
    {
      "Name" = "${var.project_name}-restricted-ssh-${var.env}"
    }
  )

  depends_on = [aws_config_configuration_recorder_status.main]
}

##############################################################################
# IAM Role for AWS Config
##############################################################################

resource "aws_iam_role" "config_role" {
  count = var.enable_config_rule ? 1 : 0

  name = "${var.project_name}-config-role-${var.env}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "config.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = merge(
    local.common_tags,
    {
      "Name" = "${var.project_name}-config-role-${var.env}"
    }
  )
}

resource "aws_iam_role_policy_attachment" "config_policy" {
  count = var.enable_config_rule ? 1 : 0

  role       = aws_iam_role.config_role[0].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/ConfigRole"
}

resource "aws_iam_role_policy" "config_s3" {
  count = var.enable_config_rule ? 1 : 0

  name = "${var.project_name}-config-s3-policy-${var.env}"
  role = aws_iam_role.config_role[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "ConfigS3Bucket"
        Effect = "Allow"
        Action = [
          "s3:GetBucketVersioning",
          "s3:PutObject",
          "s3:GetObject"
        ]
        Resource = [
          aws_s3_bucket.config_bucket[0].arn,
          "${aws_s3_bucket.config_bucket[0].arn}/*"
        ]
      }
    ]
  })
}

##############################################################################
# EventBridge Rule: Config Compliance Change Detection
##############################################################################

resource "aws_cloudwatch_event_rule" "config_compliance_change" {
  count = var.enable_config_rule && var.remediation_enabled ? 1 : 0

  name        = "${var.project_name}-config-compliance-change-${var.env}"
  description = "Trigger SSM remediation when Config detects non-compliant security groups"

  event_pattern = jsonencode({
    source      = ["aws.config"]
    detail-type = ["Config Rules - Compliance Change"]
    detail = {
      messageType    = ["ComplianceChangeNotification"]
      configRuleName = [aws_config_config_rule.restricted_ssh[0].name]
      complianceType = ["NON_COMPLIANT"]
      newEvaluationResult = {
        complianceType = ["NON_COMPLIANT"]
      }
    }
  })

  tags = merge(
    local.common_tags,
    {
      "Name" = "${var.project_name}-config-compliance-change-${var.env}"
    }
  )
}

##############################################################################
# EventBridge Target: SSM Automation
##############################################################################

resource "aws_cloudwatch_event_target" "ssm_automation" {
  count = var.enable_config_rule && var.remediation_enabled ? 1 : 0

  rule      = aws_cloudwatch_event_rule.config_compliance_change[0].name
  target_id = "${var.project_name}-ssm-remediation-${var.env}"
  arn       = "arn:aws:ssm:${data.aws_region.current.name}::automation-definition/AWS-DisablePublicAccessForSecurityGroup"
  role_arn  = aws_iam_role.eventbridge_remediation[0].arn

  http_parameters {
    path_parameter_values = []
    query_string_parameters = {
      AutomationAssumeRole = aws_iam_role.ssm_automation[0].arn
    }
  }

  retry_policy {
    maximum_event_age      = var.remediation_retry_seconds
    maximum_retry_attempts = var.remediation_retry_attempts
  }

  dead_letter_config {
    arn = aws_sqs_queue.remediation_dlq[0].arn
  }
}

##############################################################################
# IAM Role for EventBridge (Scoped Least Privilege)
##############################################################################

resource "aws_iam_role" "eventbridge_remediation" {
  count = var.enable_config_rule && var.remediation_enabled ? 1 : 0

  name = "${var.project_name}-eventbridge-remediation-${var.env}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowEventBridgeAssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "events.amazonaws.com"
        }
        Action = "sts:AssumeRole"
        Condition = {
          StringEquals = {
            "aws:SourceAccount" = data.aws_caller_identity.current.account_id
          }
        }
      }
    ]
  })

  tags = merge(
    local.common_tags,
    {
      "Name" = "${var.project_name}-eventbridge-remediation-${var.env}"
    }
  )
}

resource "aws_iam_role_policy" "eventbridge_ssm_policy" {
  count = var.enable_config_rule && var.remediation_enabled ? 1 : 0

  name = "${var.project_name}-eventbridge-ssm-policy-${var.env}"
  role = aws_iam_role.eventbridge_remediation[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowSSMAutomationExecution"
        Effect = "Allow"
        Action = [
          "ssm:StartAutomationExecution"
        ]
        Resource = [
          local.ssm_automation_document_arn
        ]
      },
      {
        Sid    = "AllowSSMAutomationMonitoring"
        Effect = "Allow"
        Action = [
          "ssm:GetAutomationExecution"
        ]
        Resource = [
          "arn:aws:ssm:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:automation-execution/*"
        ]
      }
    ]
  })
}

##############################################################################
# IAM Role for SSM Automation (Execution Role)
##############################################################################

resource "aws_iam_role" "ssm_automation" {
  count = var.enable_config_rule && var.remediation_enabled ? 1 : 0

  name = "${var.project_name}-ssm-automation-${var.env}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowSSMAssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ssm.amazonaws.com"
        }
        Action = "sts:AssumeRole"
        Condition = {
          StringEquals = {
            "aws:SourceAccount" = data.aws_caller_identity.current.account_id
          }
        }
      }
    ]
  })

  tags = merge(
    local.common_tags,
    {
      "Name" = "${var.project_name}-ssm-automation-${var.env}"
    }
  )
}

resource "aws_iam_role_policy" "ssm_automation_policy" {
  count = var.enable_config_rule && var.remediation_enabled ? 1 : 0

  name = "${var.project_name}-ssm-automation-policy-${var.env}"
  role = aws_iam_role.ssm_automation[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowSecurityGroupModification"
        Effect = "Allow"
        Action = [
          "ec2:RevokeSecurityGroupIngress",
          "ec2:DescribeSecurityGroups"
        ]
        Resource = [
          "arn:aws:ec2:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:security-group/*"
        ]
        Condition = {
          StringEquals = {
            "ec2:vpc" = "arn:aws:ec2:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:vpc/${var.vpc_id}"
          }
        }
      }
    ]
  })
}

##############################################################################
# SQS Dead Letter Queue for Failed Remediation Attempts
##############################################################################

resource "aws_sqs_queue" "remediation_dlq" {
  count = var.enable_config_rule && var.remediation_enabled ? 1 : 0

  name                        = "${var.project_name}-remediation-dlq-${var.env}.fifo"
  fifo_queue                  = true
  content_based_deduplication = true
  message_retention_seconds   = 1209600 # 14 days
  kms_master_key_id           = "alias/aws/sqs"

  tags = merge(
    local.common_tags,
    {
      "Name" = "${var.project_name}-remediation-dlq-${var.env}"
    }
  )
}

##############################################################################
# CloudWatch Log Group for EventBridge Rule Execution
##############################################################################

resource "aws_cloudwatch_log_group" "remediation_logs" {
  count = var.enable_config_rule && var.remediation_enabled ? 1 : 0

  name              = "/aws/events/${var.project_name}-remediation-${var.env}"
  retention_in_days = 30
  kms_key_id        = aws_kms_key.cloudwatch_logs[0].arn

  tags = merge(
    local.common_tags,
    {
      "Name" = "${var.project_name}-remediation-logs-${var.env}"
    }
  )
}

##############################################################################
# Data Sources
##############################################################################

data "aws_caller_identity" "current" {}

data "aws_region" "current" {}
