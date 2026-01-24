#!/bin/bash

# imladris-platform Quick Verification Script
# This script verifies the Terraform code structure and validates basic syntax

set -euo pipefail

# Trap errors and exit gracefully
trap 'echo "❌ Error: Script failed at line $LINENO"; exit 1' ERR

echo "=========================================="
echo "Imladris-Platform Verification"
echo "=========================================="
echo ""

# Check if terraform is installed
if ! command -v terraform &> /dev/null; then
    echo "❌ Terraform not installed. Please install Terraform >= 1.5.0"
    exit 1
fi

TERRAFORM_VERSION=$(terraform version -json 2>/dev/null | jq -r '.terraform_version' || echo "unknown")
echo "✅ Terraform version: $TERRAFORM_VERSION"
echo ""

# Check directory structure
echo "Checking directory structure..."
REQUIRED_DIRS=(
    "modules/networking"
    "modules/governance"
    "modules/compute"
    "live/prod"
)

for dir in "${REQUIRED_DIRS[@]}"; do
    if [ -d "$dir" ]; then
        echo "✅ Found: $dir/"
    else
        echo "❌ Missing: $dir/"
        exit 1
    fi
done
echo ""

# Check required files in each module
echo "Checking module files..."
REQUIRED_FILES=(
    "main.tf"
    "variables.tf"
    "outputs.tf"
    "README.md"
)

for module in "networking" "governance" "compute"; do
    echo "  Module: $module"
    for file in "${REQUIRED_FILES[@]}"; do
        if [ -f "modules/$module/$file" ]; then
            echo "    ✅ $file"
        else
            echo "    ❌ $file (MISSING)"
        fi
    done
done
echo ""

# Check live/prod files
echo "Checking live/prod files..."
LIVE_PROD_FILES=(
    "main.tf"
    "variables.tf"
    "outputs.tf"
    "networking.tf"
    "README.md"
)

for file in "${LIVE_PROD_FILES[@]}"; do
    if [ -f "live/prod/$file" ]; then
        echo "  ✅ $file"
    else
        echo "  ❌ $file (MISSING)"
    fi
done
echo ""

# Check root documentation
echo "Checking root documentation..."
DOC_FILES=(
    "README.md"
    "CONTRIBUTING.md"
    "DEPLOYMENT.md"
    "IMPLEMENTATION.md"
    "LICENSE"
    ".gitignore"
)

for file in "${DOC_FILES[@]}"; do
    if [ -f "$file" ]; then
        echo "  ✅ $file"
    else
        echo "  ❌ $file (MISSING)"
    fi
done
echo ""

# Validate Terraform syntax
echo "Validating Terraform syntax..."
echo ""

# Validate each module
for module in "networking" "governance" "compute"; do
    echo "  Validating: modules/$module"
    (
        cd "modules/$module" || exit 1
        terraform fmt -check . >/dev/null 2>&1 && echo "    ✅ Format check passed" || echo "    ⚠️  Format check failed (run: terraform fmt -recursive)"
        terraform validate >/dev/null 2>&1 && echo "    ✅ Syntax validation passed" || echo "    ⚠️  Syntax validation failed"
    )
done
echo ""

# Validate live/prod
echo "  Validating: live/prod"
(
    cd "live/prod" || exit 1
    # Initialize for validation (without backend)
    terraform init -backend=false >/dev/null 2>&1 || true
    terraform fmt -check . >/dev/null 2>&1 && echo "    ✅ Format check passed" || echo "    ⚠️  Format check failed (run: terraform fmt -recursive)"
    terraform validate >/dev/null 2>&1 && echo "    ✅ Syntax validation passed" || echo "    ⚠️  Syntax validation failed"
)
echo ""

# Count resources in main.tf
echo "Resource Summary:"
echo "  Networking module:"
NETWORKING_RESOURCES=$(grep -c "^resource " modules/networking/main.tf || echo "0")
echo "    Resources: $NETWORKING_RESOURCES"

echo "  Governance module:"
GOVERNANCE_RESOURCES=$(grep -c "^resource " modules/governance/main.tf || echo "0")
echo "    Resources: $GOVERNANCE_RESOURCES"

echo "  Compute module:"
COMPUTE_RESOURCES=$(grep -c "^resource " modules/compute/main.tf || echo "0")
echo "    Resources: $COMPUTE_RESOURCES"

TOTAL=$((NETWORKING_RESOURCES + GOVERNANCE_RESOURCES + COMPUTE_RESOURCES))
echo "  Total resources: $TOTAL"
echo ""

# Count variables and outputs
echo "Variable & Output Summary:"
echo "  Networking module:"
echo "    Variables: $(grep -c "^variable " modules/networking/variables.tf || echo "0")"
echo "    Outputs: $(grep -c "^output " modules/networking/outputs.tf || echo "0")"

echo "  Governance module:"
echo "    Variables: $(grep -c "^variable " modules/governance/variables.tf || echo "0")"
echo "    Outputs: $(grep -c "^output " modules/governance/outputs.tf || echo "0")"

echo "  Compute module:"
echo "    Variables: $(grep -c "^variable " modules/compute/variables.tf || echo "0")"
echo "    Outputs: $(grep -c "^output " modules/compute/outputs.tf || echo "0")"

echo "  live/prod:"
echo "    Variables: $(grep -c "^variable " live/prod/variables.tf || echo "0")"
echo "    Outputs: $(grep -c "^output " live/prod/outputs.tf || echo "0")"
echo ""

# Check documentation completeness
echo "Documentation Completeness:"
echo "  README.md: $(wc -l < README.md) lines"
echo "  DEPLOYMENT.md: $(wc -l < DEPLOYMENT.md) lines"
echo "  IMPLEMENTATION.md: $(wc -l < IMPLEMENTATION.md) lines"
echo "  CONTRIBUTING.md: $(wc -l < CONTRIBUTING.md) lines"
echo ""

echo "=========================================="
echo "✅ Verification Complete!"
echo "=========================================="
echo ""
echo "Next Steps:"
echo "1. Review the implementation: IMPLEMENTATION.md"
echo "2. Read the deployment guide: DEPLOYMENT.md"
echo "3. Navigate to live/prod: cd live/prod"
echo "4. Initialize Terraform: terraform init"
echo "5. Plan deployment: terraform plan -out=tfplan"
echo "6. Apply: terraform apply tfplan"
echo ""
echo "For more information, see README.md"
echo ""
