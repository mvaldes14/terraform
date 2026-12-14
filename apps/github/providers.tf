terraform {
  required_providers {
    github = {
      source  = "integrations/github"
      version = "6.9.1"
    }
    vault = {
      source  = "hashicorp/vault"
      version = "5.10.1"
    }
  }
}

provider "github" {
  owner = "mvaldes14"
  token = local.github_secrets["github_token"]
}
