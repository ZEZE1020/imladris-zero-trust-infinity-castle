output "eventbridge_rule_arn" {
  description = "ARN of the EventBridge rule for compliance change detection"
  value       = var.remediation_enabled && var.enable_config_rule ? aws_cloudwatch_event_rule.config_compliance_change[0].arn : null
}

output "eventbridge_rule_name" {
  description = "Name of the EventBridge rule for compliance change detection"
  value       = var.remediation_enabled && var.enable_config_rule ? aws_cloudwatch_event_rule.config_compliance_change[0].name : null
}

output "config_rule_arn" {
  description = "ARN of the AWS Config rule for SSH port detection"
  value       = var.enable_config_rule ? aws_config_config_rule.restricted_ssh[0].arn : null
}

output "config_rule_name" {
  description = "Name of the AWS Config rule for SSH port detection"
  value       = var.enable_config_rule ? aws_config_config_rule.restricted_ssh[0].name : null
}

output "config_recorder_status" {
  description = "Status of the AWS Config recorder"
  value       = var.enable_config_rule ? aws_config_configuration_recorder_status.main[0].is_enabled : null
}

output "eventbridge_role_arn" {
  description = "ARN of the EventBridge remediation role (scoped least privilege)"
  value       = var.remediation_enabled && var.enable_config_rule ? aws_iam_role.eventbridge_remediation[0].arn : null
}

output "ssm_automation_role_arn" {
  description = "ARN of the SSM Automation execution role"
  value       = var.remediation_enabled && var.enable_config_rule ? aws_iam_role.ssm_automation[0].arn : null
}

output "remediation_dlq_url" {
  description = "URL of the SQS dead letter queue for failed remediation attempts"
  value       = var.remediation_enabled && var.enable_config_rule ? aws_sqs_queue.remediation_dlq[0].url : null
}

output "remediation_dlq_arn" {
  description = "ARN of the SQS dead letter queue for failed remediation attempts"
  value       = var.remediation_enabled && var.enable_config_rule ? aws_sqs_queue.remediation_dlq[0].arn : null
}

output "config_bucket_name" {
  description = "Name of the S3 bucket for AWS Config snapshots"
  value       = var.enable_config_rule ? aws_s3_bucket.config_bucket[0].id : null
}

output "cloudwatch_log_group_name" {
  description = "Name of the CloudWatch log group for remediation events"
  value       = var.remediation_enabled && var.enable_config_rule ? aws_cloudwatch_log_group.remediation_logs[0].name : null
}

output "remediation_enabled" {
  description = "Whether automatic remediation is enabled"
  value       = var.remediation_enabled && var.enable_config_rule
}
