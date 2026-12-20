terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "5.8.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "3.6.3"
    }
  }
}

provider "aws" {
  region = var.region

  assume_role {
    role_arn     = "arn:aws:iam::375195053376:role/TerraformComputeAccess"
    session_name = "terraform-provision-aws"
  }

  default_tags {
    tags = local.common_tags
  }
}
