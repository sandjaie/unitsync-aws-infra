# Bootstrap

This stack is applied once per infrastructure account from local state. It creates the OpenTofu remote state bucket, encryption, and access controls.

## What's completed

Track one-time bootstrap progress here. Check an item only after `tofu plan` was reviewed and `tofu apply` succeeded in the intended account.

- [x] **Shared** (`494506752611`, `unitsync-shared-admin`)
  - Planned and applied with `shared.tfvars.example`
  - State bucket: `us-tfstate-shared-ap-south-1-reg-01`
  - Encryption: customer-managed KMS (`enable_state_kms = true` by default)
- [ ] **Staging** (`928747699841`, `unitsync-staging-admin`)
  - `tofu plan -var-file=staging.tfvars.example`
  - `tofu apply -var-file=staging.tfvars.example`
  - Expected bucket: `us-tfstate-stg-ap-south-1-reg-01`
  - Expected encryption: SSE-S3 (`AES256`, `enable_state_kms = false`)
- [ ] **Production** (`982503294631`, `unitsync-production-admin`)
  - `tofu plan -var-file=production.tfvars.example`
  - `tofu apply -var-file=production.tfvars.example`
  - Expected bucket: `us-tfstate-prod-ap-south-1-reg-01`
  - Expected encryption: customer-managed KMS

## Bootstrap outputs

After apply, `tofu output` shows:

| Output | Shared example | Needed? |
| --- | --- | --- |
| `account_id` | `494506752611` | Yes — confirms the correct AWS account was bootstrapped |
| `state_bucket_name` | `us-tfstate-shared-ap-south-1-reg-01` | Yes — verify bucket naming before Terragrunt init |
| `state_kms_key_arn` | KMS ARN, or `null` when KMS is disabled | Yes for shared/production; staging expects `null` |

These three outputs are enough for bootstrap. Terragrunt stacks do not read bootstrap outputs; they use `state_bucket_name` from each environment's `env.hcl` and `root.hcl`. Extra outputs such as bucket ARN or KMS alias would only help manual verification and are optional.

Record non-secret output values in your setup notes if useful. Do not commit secrets or local state files.

State bucket encryption is configurable per account:

- `shared` and `production` use a customer-managed KMS key by default.
- `staging` sets `enable_state_kms = false` and uses SSE-S3 (`AES256`) to avoid a customer-managed KMS key.

Do not run this until the AWS account/profile is selected intentionally.

```bash
cd bootstrap
tofu init
tofu plan -var-file=staging.tfvars.example
tofu apply -var-file=staging.tfvars.example
```

Run the same bootstrap flow in the production account before production planning:

```bash
tofu plan -var-file=production.tfvars.example
tofu apply -var-file=production.tfvars.example
```

Run the same bootstrap flow in the shared account before applying shared resources such as ECR:

```bash
tofu plan -var-file=shared.tfvars.example
tofu apply -var-file=shared.tfvars.example
```

The committed `*.tfvars.example` files contain only non-secret account bootstrap values. Keep real `*.tfvars` files local if you create overrides.

After the bucket exists, add a backend block for this bootstrap stack and migrate its state:

```bash
tofu init -migrate-state
```

Environment stacks use Terragrunt-generated S3 backend config from `root.hcl`.

