provider "vault" {
  address          = "https://vault.mvaldes.dev"
  skip_child_token = true

  auth_login {
    path = "auth/kubernetes/login"

    parameters = {
      role = "atlantis"
      jwt  = file("/var/run/secrets/kubernetes.io/serviceaccount/token")
    }
  }
}

data "vault_kv_secret_v2" "cloudflare" {
  mount = "terraform"
  name  = "cloudflare"
}

locals {
  cloudflare_secrets = data.vault_kv_secret_v2.cloudflare.data
}
