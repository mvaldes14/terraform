# GitHub

Manages all `mvaldes14` GitHub repositories from a single loopable map, via the
[`github-repo`](../../modules/github-repo) module.

## Layout

| File           | Purpose                                                                 |
| -------------- | ---------------------------------------------------------------------- |
| `repos.tf`     | `repositories` map (add repos here) + `module.repositories` loop         |
| `data.tf`      | Data sources (e.g. the externally-managed `blog` repo)                  |
| `variables.tf` | Sensitive inputs: DockerHub creds, Bedrock key, event webhook URL      |
| `providers.tf` | Provider `integrations/github` `6.9.1`, owner `mvaldes14`               |
| `state.tf`     | S3 backend: `mvaldes-terraform-state`, key `github/terraform.tfstate`   |
| `imports.tf`  | Imports every configured repository into the new state                  |

## Auth

At plan/apply time, Atlantis authenticates to Vault using its Kubernetes service-account JWT. The app reads credentials from KV v2 mount `terraform`, path `github`. Required keys: `github_token`, `dockerhub_token`, `dockerhub_username`, `bedrock_api_key`, and `gh_events_url`. Remove corresponding Terraform Cloud workspace variables after confirming Vault values and a successful plan. The S3 backend assumes `arn:aws:iam::375195053376:role/TerraformStateAccess`; initial AWS credentials must permit that role assumption.

## Add a repository

Append an entry to `local.repositories` in `repos.tf`. The map key is the repo name:

```hcl
"my-new-repo" = {
  name                     = "my-new-repo"
  license                  = "MIT"
  topics                   = ["homelab"]
  visibility               = "public"   # or "private"
  enable_dockerhub_secrets = false      # true injects DockerHub Actions secrets
  enable_bedrock_secret    = false      # true injects BEDROCK_API_KEY
}
```

Each entry drives one `github-repo` module instance. An event webhook (all
events) is attached to every repo via `var.gh_events_url`.

### Options

| Key                        | Effect                                                              |
| -------------------------- | ------------------------------------------------------------------ |
| `visibility`               | `public` or `private` (validated in the module)                    |
| `topics`                   | List of repo topics                                                |
| `license`                  | License template (`MIT`, `apache-2.0`, …)                          |
| `enable_dockerhub_secrets` | When `true`, sets `DOCKERHUB_TOKEN` / `DOCKERHUB_USERNAME` secrets |
| `enable_bedrock_secret`    | When `true`, sets the `BEDROCK_API_KEY` secret                     |
| `archived`                 | Present on archived repos (see `linear.nvim`, `todoist.nvim`)      |

## State migration and repository imports

State is stored in S3 bucket `mvaldes-terraform-state` at
`github/terraform.tfstate` in `us-east-1`, with native S3 lockfile locking.
The backend assumes `arn:aws:iam::375195053376:role/TerraformStateAccess`.

`imports.tf` imports every entry in `local.repositories` into this state. The
old Terraform Cloud state is not migrated automatically; initialize the S3
backend and apply the imports before disabling or deleting the old workspace.
Review the plan carefully to confirm imports are planned rather than creates
or destructive updates.

## Note on structure

This is one Terraform root module, so all `*.tf` files load into a single
state. Separate concerns by **file** (`repos.tf`, `actions.tf`, …), not by
subfolder — Terraform does not recurse into subdirectories, and repo-scoped
resources (secrets, webhooks) belong in the same state as the repos they attach to.
