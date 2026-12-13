# Vault

Codifies the HashiCorp Vault server config (mounts, policies, auth) so the setup
is reproducible. This is the *configurator* — the [`vault-secrets`](../../modules/vault-secrets)
module is the *reader* other apps use to pull secrets back out.

## Layout

| File           | Purpose                                                        |
| -------------- | ------------------------------------------------------------- |
| `providers.tf` | `hashicorp/vault` `5.10.1`, address, token auth via env        |
| `state.tf`     | S3 backend: `mvaldes-terraform-state`, key `vault/terraform.tfstate` |
| `variables.tf` | `vault_address`                                              |
| `mounts.tf`    | KV secret engines (loop over `local.kv_mounts`)              |
| `policies.tf`  | ACL policies — auto-discovered from `policies/*.hcl`          |
| `auth.tf`      | Auth backends (loop over `local.auth_backends`)              |

## Auth

Provider reads `VAULT_TOKEN` from the environment and `var.vault_address`
(default `https://vault.mvaldes.dev`). Configure credentials for
`arn:aws:iam::375195053376:role/TerraformStateAccess` so Terraform can access
S3 state. The S3 backend assumes this role.

## State migration

The backend is S3: bucket `mvaldes-terraform-state`, key
`vault/terraform.tfstate`, region `us-east-1`. To migrate the existing Terraform
Cloud state, run `terraform init -migrate-state` with AWS credentials that can
assume the state-access role, then verify state and plan before applying.

## Add things

- **Secret engine** → append to `local.kv_mounts` in `mounts.tf`.
- **Policy** → drop `policies/<name>.hcl`; it's picked up automatically.
- **Auth method** → append to `local.auth_backends` in `auth.tf`.

## Import existing config

Your Vault is already set up, so import rather than recreate. IDs are just the paths:

```bash
terraform import 'vault_mount.kv["secret"]'          secret
terraform import 'vault_policy.this["readonly"]'     readonly
terraform import 'vault_auth_backend.this["userpass"]' userpass
```

Make the config (map entry / `.hcl` file) match what exists first, then import so
plan shows no changes.
