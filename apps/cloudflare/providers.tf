terraform {
  # import blocks with for_each and an expression `id` require Terraform >= 1.7.
  required_version = ">= 1.7"

  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "5.22.0"
    }
    vault = {
      source  = "hashicorp/vault"
      version = "5.10.1"
    }
  }
}

provider "cloudflare" {
  api_token = local.cloudflare_secrets["cloudflare_api_key"]
}
