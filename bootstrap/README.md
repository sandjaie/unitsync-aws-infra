# Bootstrap

> **Historical instructions:** UnitSync was retired on 23 October 2026. The shared and staging state buckets were deleted; the shared KMS key is scheduled for deletion on 30 October. The completion checklist below records the original bootstrap, not current resources. Read the [teardown record](../README.md#project-retired--teardown-on-23-october-2026) before using these commands. Do not re-bootstrap without a new explicit request.

This stack is applied once per infrastructure account from local state. It creates the OpenTofu remote state bucket, encryption, and access controls.

## What's completed

Track one-time bootstrap progress here. Check an item only after `tofu plan` was reviewed and `tofu apply` succeeded in the intended account.

- [x] **Shared** (`222222222222`, `unitsync-shared-admin`)
  - Planned and applied with `shared.tfvars.example`
  - State bucket: `us-tfstate-shared-ap-south-1-reg-01`
  - Encryption: customer-managed KMS (`enable_state_kms = true` by default)
  - [x] Re-applied after adding `state_reader_account_ids` (staging + production) so those accounts can read `shared/registry` state for the Terragrunt `dependency "registry"` block used by `backend-service` — see "Cross-account state read" below.
  - [x] Migrated this stack's own state off local disk into `s3://us-tfstate-shared-ap-south-1-reg-01/bootstrap/tofu.tfstate` via `tofu init -backend-config=shared.s3.tfbackend -migrate-state` — see "Moving bootstrap's own state off local disk" below.
- [x] **Staging** (`333333333333`, `unitsync-staging-admin`)
  - Planned and applied with `staging.tfvars.example`
  - State bucket: `us-tfstate-stg-ap-south-1-reg-01`
  - Encryption: SSE-S3 (`AES256`, `enable_state_kms = false`)
  - [x] State lives in `s3://us-tfstate-stg-ap-south-1-reg-01/bootstrap/tofu.tfstate` (re-registered via `tofu import` after an accidental local-state deletion during migration; `tofu plan -var-file=staging.tfvars.example` confirms "No changes" against the real bucket/versioning/encryption/public-access-block resources).
- [ ] **Production** (`444444444444`, `unitsync-production-admin`)
  - `tofu plan -var-file=production.tfvars.example`
  - `tofu apply -var-file=production.tfvars.example`
  - Expected bucket: `us-tfstate-prod-ap-south-1-reg-01`
  - Expected encryption: customer-managed KMS

## Bootstrap outputs

After apply, `tofu output` shows:

| Output | Shared example | Needed? |
| --- | --- | --- |
| `account_id` | `222222222222` | Yes — confirms the correct AWS account was bootstrapped |
| `state_bucket_name` | `us-tfstate-shared-ap-south-1-reg-01` | Yes — verify bucket naming before Terragrunt init |
| `state_kms_key_arn` | KMS ARN, or `null` when KMS is disabled | Yes for shared/production; staging expects `null` |

These three outputs are enough for bootstrap. Terragrunt stacks do not read bootstrap outputs; they use `state_bucket_name` from each environment's `env.hcl` and `root.hcl`. Extra outputs such as bucket ARN or KMS alias would only help manual verification and are optional.

Record non-secret output values in your setup notes if useful. Do not commit secrets or local state files.

State bucket encryption is configurable per account:

- `shared` and `production` use a customer-managed KMS key by default.
- `staging` sets `enable_state_kms = false` and uses SSE-S3 (`AES256`) to avoid a customer-managed KMS key.

Do not run this until the AWS account/profile is selected intentionally.

**First apply in any account must use local state**, via `-backend=false`. `backend.tf` declares a partial `s3` backend so already-bootstrapped accounts (shared, staging) can point `tofu` at their own bucket — but that same block means a plain `tofu init` in a brand-new account will try to validate against a bucket that doesn't exist yet and fail. Always pass `-backend=false` for the very first init in an account that hasn't been bootstrapped:

```bash
cd bootstrap
AWS_PROFILE=unitsync-staging-admin tofu init -backend=false
AWS_PROFILE=unitsync-staging-admin tofu plan -var-file=staging.tfvars.example
AWS_PROFILE=unitsync-staging-admin tofu apply -var-file=staging.tfvars.example
```

Run the same bootstrap flow in the production account before production planning:

```bash
AWS_PROFILE=unitsync-production-admin tofu init -backend=false
AWS_PROFILE=unitsync-production-admin tofu plan -var-file=production.tfvars.example
AWS_PROFILE=unitsync-production-admin tofu apply -var-file=production.tfvars.example
```

Run the same bootstrap flow in the shared account before applying shared resources such as ECR:

```bash
AWS_PROFILE=unitsync-shared-admin tofu init -backend=false
# First copy shared.tfvars.example to shared.tfvars and fill in the reader IDs.
AWS_PROFILE=unitsync-shared-admin tofu plan -var-file=shared.tfvars
AWS_PROFILE=unitsync-shared-admin tofu apply -var-file=shared.tfvars
```

Only *after* that first apply succeeds (the account's bucket now exists) should you migrate to the remote backend — see "Moving bootstrap's own state off local disk" below.

The committed `*.tfvars.example` files contain only non-secret account bootstrap values. Keep real `*.tfvars` files local if you create overrides.

## Cross-account state read

Staging/production Terragrunt stacks (e.g. `backend-service`) declare a `dependency "registry"` block pointing at `envs/shared/registry`. Resolving that dependency reads `shared/registry/tofu.tfstate` directly from the shared bucket using whichever AWS credentials are active in the calling account — mock outputs only cover an unapplied/missing state, not an `AccessDenied` error.

`state_reader_account_ids` (set in your private `shared.tfvars` to the staging and production account IDs) makes the shared bootstrap stack create:

- An S3 bucket policy granting those accounts `s3:GetObject` on `shared/*` keys and `s3:ListBucket` on the bucket (scoped to the `shared/*` prefix via condition) — OpenTofu's S3 backend requires both for state reads, not just `GetObject`.
- A KMS key policy granting those accounts `kms:Decrypt` / `kms:DescribeKey`, gated to `kms:ViaService = s3.ap-south-1.amazonaws.com`.

Leave `state_reader_account_ids` unset (default `[]`) on the staging and production bootstrap stacks; nothing outside the shared account currently needs to read their state cross-account.

## Moving bootstrap's own state off local disk

Bootstrap starts with local state (`terraform.tfstate`, via `tofu init -backend=false`) because the bucket it manages doesn't exist yet on first apply — trying to point `tofu init` at the S3 backend before that bucket exists fails outright, since the S3 backend doesn't create its own bucket. **Never commit that local state file** — `*.tfstate` is git-ignored repo-wide, and state can contain sensitive values. Once the bucket exists (i.e. right after the first successful apply in that account), migrate bootstrap's own state into the bucket it just created, the same way every other stack in this repo stores state:

```bash
cd bootstrap
AWS_PROFILE=unitsync-shared-admin tofu init -backend-config=shared.s3.tfbackend -migrate-state
```

Answer `yes` when prompted to copy existing state to the new backend (or pass `-force-copy` to skip the prompt). Repeat with the matching profile/`*.s3.tfbackend` file after bootstrapping staging (`staging.s3.tfbackend`) or production (`production.s3.tfbackend`). This migration must happen *after* the first apply, never before — the S3 backend requires the bucket to already exist, and that bucket is exactly what this stack's first apply creates (see the `-backend=false` first-apply flow above).

After a successful migration, `tofu` confirms state now lives in `s3://<bucket>/bootstrap/tofu.tfstate` and you can safely delete the local copies:

```bash
rm -f terraform.tfstate terraform.tfstate.backup staging.tfstate
```

The empty `backend "s3" {}` block lives in `backend.tf`; the per-account bucket/key/region are supplied via the committed (non-secret) `*.s3.tfbackend` files, not hardcoded, since each account's bootstrap stack must point at its own bucket.

Environment stacks (under `envs/`) never touch this — they use Terragrunt-generated S3 backend config from `root.hcl` and always store state remotely from the start.

