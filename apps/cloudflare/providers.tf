terraform {
  # import blocks with for_each and an expression `id` require Terraform >= 1.7.
  required_version = ">= 1.7"

  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "5.22.0"
    }
  }
}

provider "cloudflare" {
  api_token = var.cloudflare_api_key
}
