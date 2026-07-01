# Empty/partial backend block. Bootstrap manages its own state bucket per
# account, so the concrete bucket/key/region must be supplied at init time
# via one of the per-account *.s3.tfbackend files below — never hardcoded
# here, since the same config would otherwise point every account at the
# same bucket.
#
# IMPORTANT: this block only applies AFTER an account's bucket already
# exists. The very first `tofu init` in a brand-new account must pass
# `-backend=false` (plain local state) — the S3 backend does not create its
# own bucket, so pointing it at a *.s3.tfbackend file before the first apply
# fails outright. Once the first apply creates the bucket, migrate:
#
#   AWS_PROFILE=unitsync-shared-admin     tofu init -backend-config=shared.s3.tfbackend     -migrate-state
#   AWS_PROFILE=unitsync-staging-admin    tofu init -backend-config=staging.s3.tfbackend    -migrate-state
#   AWS_PROFILE=unitsync-production-admin tofu init -backend-config=production.s3.tfbackend -migrate-state
#
# See README.md ("Cross-account state read" / state storage) for details.
terraform {
  backend "s3" {}
}
