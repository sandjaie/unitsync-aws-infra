# Empty/partial backend block. Bootstrap manages its own state bucket per
# account, so the concrete bucket/key/region must be supplied at init time
# via one of the per-account *.s3.tfbackend files below — never hardcoded
# here, since the same config would otherwise point every account at the
# same bucket.
#
#   AWS_PROFILE=unitsync-shared-admin     tofu init -backend-config=shared.s3.tfbackend     -migrate-state
#   AWS_PROFILE=unitsync-staging-admin    tofu init -backend-config=staging.s3.tfbackend    -migrate-state
#   AWS_PROFILE=unitsync-production-admin tofu init -backend-config=production.s3.tfbackend -migrate-state
#
# See README.md ("Cross-account state read" / state storage) for details.
terraform {
  backend "s3" {}
}
