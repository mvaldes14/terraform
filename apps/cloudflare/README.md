# Cloudflare DNS

Manages Cloudflare DNS records for internal services using a single, loopable list.

## Layout

| File          | Purpose                                                        |
| ------------- | ------------------------------------------------------------- |
| `records.tf`  | `dns_records` list (append here) + map + `cloudflare_dns_record.this` loop |
| `imports.tf`  | `existing_record_ids` map + `for_each` import block            |
| `variables.tf`| `cloudflare_zone_id`                                           |
| `providers.tf`| Provider `cloudflare/cloudflare` `5.22.0`                      |
| `state.tf`    | S3 backend: `mvaldes-terraform-state`, key `cloudflare/terraform.tfstate` |

## Auth

At plan/apply time, Atlantis authenticates to Vault using its Kubernetes service-account JWT. The app reads secrets from KV v2 mount `terraform`, path `cloudflare`. Required keys: `cloudflare_api_key`, `cloudflare_zone_id`, and `cloudflare_tunnel_id`. Remove corresponding Terraform Cloud workspace variables after confirming Vault values and a successful plan.

## State migration

State is stored in S3 bucket `mvaldes-terraform-state` at
`cloudflare/terraform.tfstate` in `us-east-1`, with native S3 lockfile locking.
The S3 backend assumes `arn:aws:iam::375195053376:role/TerraformStateAccess`.
Initial AWS credentials must permit assuming that role.

The existing Terraform Cloud state is not migrated automatically. Initialize the
S3 backend with the migration option, then verify the state and plan before
retiring the old workspace. Keep the old workspace intact until migration is
confirmed.

## Add a new record

Append to `local.dns_records` in `records.tf`:

```hcl
{ name = "vault", type = "A", content = "192.168.1.20", comment = "Vault" },
```

Optional keys: `ttl` (default `1` = auto), `proxied` (default `false`),
`priority` (MX/SRV/URI), `zone_id` (per-record override).

## Import an existing record

1. Add the record to `local.dns_records` as above.
2. Get its Cloudflare record ID (`./scripts/list-records.sh <zone_id>`).
3. Add it to `local.existing_record_ids` in `imports.tf`, keyed `"<name>-<type>"`:

   ```hcl
   "vault-A" = "372e67954025e0ba6aab9def8b8f5a3b"
   ```

4. Plan/apply — Terraform imports it (ID format `<zone_id>/<record_id>`) and
   reconciles it to config instead of recreating it.
