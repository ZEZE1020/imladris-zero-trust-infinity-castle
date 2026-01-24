# Contributing to Imladris-Platform

Thank you for your interest in contributing to imladris-platform! This document provides guidelines for contributing.

## Getting Started

1. **Fork the repository** on GitHub
2. **Clone your fork** locally
3. **Create a feature branch** for your changes
4. **Make your changes** following the guidelines below
5. **Test your changes** thoroughly
6. **Push to your fork** and **create a Pull Request**

## Coding Standards

### Terraform (HCL) Guidelines

#### Formatting

- Use `terraform fmt` to format all HCL files
- Indentation: 2 spaces
- Line length: Maximum 120 characters where practical

```bash
# Format all Terraform files
terraform fmt -recursive
```

#### Naming Conventions

- **Resources**: snake_case (e.g., `aws_eks_cluster`, `aws_security_group`)
- **Variables**: snake_case, descriptive names (e.g., `cluster_version`, `vpc_cidr`)
- **Outputs**: snake_case (e.g., `eks_cluster_arn`, `vpc_id`)
- **Locals**: snake_case (e.g., `common_tags`, `subnet_configuration`)
- **Data sources**: snake_case (e.g., `data.aws_caller_identity.current`)

#### Code Organization

```hcl
# 1. Variable declarations
variable "env" { ... }

# 2. Local values
locals { ... }

# 3. Data sources
data "aws_availability_zones" "available" { ... }

# 4. Resources (sorted by type, then by logical dependency)
resource "aws_vpc" "main" { ... }
resource "aws_subnet" "private" { ... }

# 5. Outputs
output "vpc_id" { ... }
```

#### Comments

- Use `#` for single-line comments
- Use `##############...` for section headers
- Every module should have a header comment describing its purpose

```hcl
##############################################################################
# Networking Module
# Creates a secure, zero-trust VPC with VPC Lattice
##############################################################################

# This local value aggregates common tags for all resources
locals {
  common_tags = { ... }
}
```

#### Variable Documentation

All variables must have:
- `description`: Clear, actionable description
- `type`: Explicit type declaration
- `default`: Default value (if applicable)
- `validation`: Input validation rules

```hcl
variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  
  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0))
    error_message = "vpc_cidr must be a valid CIDR block"
  }
}
```

#### Output Documentation

All outputs must have:
- `description`: Clear, actionable description
- `value`: Output value
- Comments for complex logic

```hcl
output "vpc_id" {
  description = "The ID of the VPC"
  value       = aws_vpc.main.id
}
```

### Security Best Practices

1. **No Hardcoding**: All configuration values must be variables
   ```hcl
   # ❌ Bad
   resource "aws_security_group" "web" {
     ingress {
       from_port = 22
       to_port   = 22
     }
   }
   
   # ✅ Good
   variable "allowed_ssh_port" {
     default = 22
   }
   
   resource "aws_security_group" "web" {
     ingress {
       from_port = var.allowed_ssh_port
       to_port   = var.allowed_ssh_port
     }
   }
   ```

2. **Encryption by Default**
   - Enable encryption for all data stores
   - Use customer-managed KMS keys for sensitive data
   - Encrypt CloudWatch logs and S3 buckets

3. **Least Privilege IAM**
   - Scope IAM permissions to specific resources
   - Use conditions to further restrict access
   - Document the purpose of each permission

4. **No Secrets in Code**
   - Never commit AWS keys, passwords, or tokens
   - Use AWS Secrets Manager or Parameter Store for sensitive data
   - Use `.gitignore` to prevent accidental commits

5. **Public/Private Access**
   - Default to private endpoints
   - Require explicit enablement for public access
   - Restrict public access with CIDR blocks

## Module Development

### Module Structure

Each module should follow this structure:

```
modules/my-module/
├── main.tf              # Primary resource definitions
├── variables.tf         # Input variable declarations
├── outputs.tf           # Output value declarations
└── README.md            # Module documentation
```

### Module Documentation

Every module must have comprehensive documentation in `README.md`:

```markdown
# Module Name

Brief description of the module.

## Features

- Feature 1
- Feature 2

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| `var_name` | Description | `type` | `default` | yes/no |

## Outputs

| Name | Description |
|------|-------------|
| `output_name` | Description |

## Usage Example

\`\`\`hcl
module "example" {
  source = "./modules/example"
  
  required_var = "value"
}
\`\`\`

## Security Considerations

- Point 1
- Point 2
```

## Testing

### Terraform Validation

```bash
# Format and validate all modules
for dir in modules/*/; do
  terraform -chdir="$dir" fmt -check
  terraform -chdir="$dir" validate
done

# Validate production configuration
terraform -chdir="live/prod" init -backend=false
terraform -chdir="live/prod" validate
```

### Security Scanning

```bash
# Install tfsec for security scanning
brew install aquasecurity/tfsec/tfsec

# Scan for security issues
tfsec modules/ live/
```

### Cost Estimation

```bash
# Use Terraform's built-in plan to estimate costs
cd live/prod
terraform plan -json | jq '.resource_changes[] | select(.change.actions != ["no-op"])'
```

## Documentation

### README Guidelines

- Use clear, concise language
- Include code examples with explanations
- Document security considerations
- Provide troubleshooting guidance
- Include cost information where relevant

### Adding to README

When adding new features:

1. Document the feature in the module's README
2. Update the root README with overview information
3. Add examples showing how to use the feature
4. Document any security implications

## Submitting Changes

### Commit Message Format

```
[module] Brief description of change

Longer description explaining the context and reasoning
for the change. Wrap at 72 characters.

- Bullet point 1
- Bullet point 2

Closes #123
```

Example:
```
[compute] Add EBS CSI driver addon for persistent volumes

This enables EKS clusters to support EBS-backed persistent volumes
for stateful workloads. The addon is optional to keep baseline costs
down for applications that don't need persistent storage.

- Add enable_ebs_csi_addon variable
- Configure service account with IRSA
- Update compute module documentation

Closes #456
```

### Pull Request Template

```markdown
## Description

Brief description of the changes.

## Type of Change

- [ ] Bug fix
- [ ] New feature
- [ ] Enhancement
- [ ] Documentation

## Testing

- [ ] Terraform plan succeeds
- [ ] No security warnings (tfsec)
- [ ] Module documentation updated
- [ ] Tested with sample variables

## Checklist

- [ ] Code follows style guidelines
- [ ] Comments added for complex logic
- [ ] Documentation updated
- [ ] No hardcoded values
- [ ] Encryption enabled where applicable
- [ ] IAM policies follow least privilege
```

## Code Review Process

1. **Automated Checks**
   - Terraform formatting validation
   - Security scanning (tfsec)
   - Cost estimation

2. **Manual Review**
   - Security best practices
   - Code clarity and documentation
   - Module usability
   - Testing adequacy

3. **Approval & Merge**
   - At least one approval required
   - All checks must pass
   - Merge only after approval

## Reporting Issues

When reporting issues, please include:

1. **Description**: What is the problem?
2. **Steps to Reproduce**: How can we reproduce it?
3. **Expected Behavior**: What should happen?
4. **Actual Behavior**: What actually happens?
5. **Environment**:
   - Terraform version
   - AWS region
   - OS (Linux/macOS/Windows)
6. **Logs/Error Messages**: Full error output

## Code of Conduct

- Be respectful and constructive
- Welcome diverse perspectives
- Focus on ideas, not individuals
- Help others learn and grow

## Questions?

- Open a GitHub issue for questions
- Check existing documentation
- Review module READMEs
- Search closed issues for solutions

---

Thank you for contributing to imladris-platform!
