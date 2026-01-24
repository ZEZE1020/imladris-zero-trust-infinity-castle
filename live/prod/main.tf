terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
  }

  # Uncomment below for remote state management (S3 + DynamoDB)
  # backend "s3" {
  #   bucket         = "imladris-platform-tfstate-prod-ACCOUNT_ID"
  #   key            = "prod/terraform.tfstate"
  #   region         = "us-east-1"
  #   encrypt        = true
  #   dynamodb_table = "imladris-platform-tflock-prod"
  # }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      "Environment" = var.env
      "Project"     = var.project_name
      "ManagedBy"   = "Terraform"
      "CreatedDate" = timestamp()
    }
  }
}

provider "tls" {}
