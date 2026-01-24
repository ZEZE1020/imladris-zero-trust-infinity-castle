# Governance Module

This module implements automated security compliance and remediation for the imladris-platform. It detects non-compliant security groups and automatically remediates them without manual intervention.

## Features

- **AWS Config Rule**: Detects unrestricted inbound access on port 22 (SSH)
- **EventBridge Integration**: Real-time compliance change detection
- **SSM Automation**: Automatic remediation using AWS-DisablePublicAccessForSecurityGroup
- **Scoped IAM Policies**: Least privilege access for EventBridge and SSM roles
- **Dead Letter Queue**: Tracks failed remediation attempts
- **Audit Logging**: CloudWatch logs for all remediation events
- **No Manual Intervention Required**: Fully automated security enforcement

## Architecture

```
AWS Config Rule (SSH Detection)
        ↓
Detects Non-Compliant Security Groups (Port 22 Open)
        ↓
EventBridge Rule (Compliance Change Event)
        ↓
Triggers SSM Automation with Scoped IAM Role
        ↓
AWS-DisablePublicAccessForSecurityGroup Document
        ↓
Revokes Ingress Rules + Logs to CloudWatch/DLQ
```

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| `env` | Environment name (prod, staging, dev) | `string` | - | yes |
| `project_name` | Project name for resource naming | `string` | `"imladris"` | no |
| `vpc_id` | VPC ID for scoping security group remediation | `string` | - | yes |
| `enable_config_rule` | Enable AWS Config rule for SSH detection | `bool` | `true` | no |
| `remediation_enabled` | Enable automatic remediation for non-compliant resources | `bool` | `true` | no |
| `remediation_retry_attempts` | Number of retry attempts for SSM automation | `number` | `5` | no |
| `remediation_retry_seconds` | Seconds between retry attempts | `number` | `300` | no |
| `ssm_automation_document_arn` | ARN of the SSM document for remediation | `string` | AWS-managed document | no |
| `cost_center` | Cost center tag for billing allocation | `string` | - | yes |
| `owner` | Owner tag for resource accountability | `string` | - | yes |
| `additional_tags` | Additional tags to apply to all resources | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| `eventbridge_rule_arn` | ARN of the EventBridge compliance change detection rule |
| `eventbridge_rule_name` | Name of the EventBridge rule |
| `config_rule_arn` | ARN of the AWS Config rule |
| `config_rule_name` | Name of the AWS Config rule |
| `eventbridge_role_arn` | ARN of the EventBridge remediation role (scoped) |
| `ssm_automation_role_arn` | ARN of the SSM Automation execution role |
| `remediation_dlq_url` | URL of the dead letter queue for failed attempts |
| `remediation_dlq_arn` | ARN of the dead letter queue |
| `config_bucket_name` | Name of the S3 bucket for Config snapshots |
| `cloudwatch_log_group_name` | Name of the CloudWatch log group |
| `remediation_enabled` | Whether automatic remediation is active |

## Security Highlights

### 1. Scoped IAM Policies (Least Privilege)

**EventBridge Role**:
```json
{
  "Action": ["ssm:StartAutomationExecution"],
  "Resource": ["arn:aws:ssm:region:account:document/AWS-DisablePublicAccessForSecurityGroup"]
}
```

**SSM Automation Role**:
```json
{
  "Action": [
    "ec2:RevokeSecurityGroupIngress",
    "ec2:DescribeSecurityGroups"
  ],
  "Resource": ["arn:aws:ec2:region:account:security-group/*"],
  "Condition": {
    "StringEquals": {
      "ec2:vpc": "arn:aws:ec2:region:account:vpc/{vpc_id}"
    }
  }
}
```

### 2. Compliance Change Detection

Only non-compliant security groups trigger remediation:
- Port 22 (SSH) must not be open to 0.0.0.0/0
- No manual review required
- Automatic rollback on failure via DLQ

### 3. Dead Letter Queue for Observability

Failed remediation attempts are captured in FIFO SQS queue for:
- Audit trail
- Debugging
- Manual intervention if needed

## Usage Example

```hcl
module "governance" {
  source = "./modules/governance"

  env          = "prod"
  project_name = "imladris"
  vpc_id       = module.networking.vpc_id

  enable_config_rule    = true
  remediation_enabled   = true
  remediation_retry_attempts = 5
  remediation_retry_seconds  = 300

  cost_center = "fintech-infrastructure"
  owner       = "security-team"
}
```

## Compliance Controls

| Control | Mechanism | Fintech Applicability |
|---------|-----------|----------------------|
| SSH Detection | AWS Config Rule + EventBridge | Required (Zero Trust) |
| Automatic Remediation | SSM Automation | Recommended (Faster response) |
| Audit Logging | CloudWatch + S3 Config snapshots | Required (Compliance) |
| Least Privilege | Scoped IAM policies | Required (SOC 2 / ISO 27001) |
| Failed Remediation Tracking | SQS DLQ | Required (Observability) |

## Deployment Notes

1. **Prerequisites**: 
   - AWS Config must be enabled in your account
   - Config Recorder will be created by this module
   
2. **IAM Permissions**: User deploying this module needs:
   - `config:*`
   - `events:*`
   - `ssm:*`
   - `iam:CreateRole`, `iam:PutRolePolicy`
   - `s3:CreateBucket`, `s3:PutBucketVersioning`

3. **Remediation Behavior**:
   - Automatically revokes ingress rules on port 22 from 0.0.0.0/0
   - Does not delete the security group
   - Logs all actions to CloudWatch
   - Retries up to 5 times (configurable)

4. **Monitoring**:
   - Check CloudWatch log group: `/aws/events/{project_name}-remediation-{env}`
   - Monitor SQS DLQ for failed attempts
   - Review Config compliance dashboard in AWS Console

## Fintech Security Considerations

- **Regulatory Compliance**: Supports SOC 2, ISO 27001, PCI DSS requirements
- **Audit Trail**: All remediation actions are logged with timestamps
- **No Manual Gaps**: Automatic detection and remediation reduce human error
- **Zero Trust**: Enforces the principle that SSH should never be publicly accessible
- **Immutable Enforcement**: Once set, policies cannot be bypassed without triggering remediation

## Dependencies

- terraform >= 1.5.0
- aws >= 5.0
- VPC module must be deployed first

## Next Steps

1. Deploy this module after the networking module
2. Monitor the CloudWatch log group for remediation events
3. Review the SQS DLQ for any failed attempts
4. Deploy the compute module (EKS) to create the workload platform
