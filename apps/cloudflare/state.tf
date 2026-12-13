terraform {
  backend "s3" {
    bucket       = "mvaldes-terraform-state"
    key          = "cloudflare/terraform.tfstate"
    region       = "us-east-1"
    use_lockfile = true

    assume_role = {
      role_arn     = "arn:aws:iam::375195053376:role/TerraformStateAccess"
      session_name = "terraform-state"
    }
  }
}
