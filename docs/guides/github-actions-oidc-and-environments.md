# GitHub Actions OIDC and Environments

This guide completes the CI/CD trust setup for UnitSync AWS infrastructure.

**Current focus: staging only.** Apply the staging stack and configure the GitHub `staging` environment now. Production OIDC and the GitHub `production` environment remain scaffolded but deferred until staging CI/CD is validated and production apply is explicitly approved.

## 1) Apply staging OIDC stack

```bash
cd envs/staging/github-oidc
AWS_PROFILE=unitsync-staging-admin terragrunt init
AWS_PROFILE=unitsync-staging-admin terragrunt plan
AWS_PROFILE=unitsync-staging-admin terragrunt apply
```

Collect the staging role ARN:

```bash
cd envs/staging/github-oidc
AWS_PROFILE=unitsync-staging-admin terragrunt output -raw role_arn
```

## 2) Configure GitHub `staging` environment

In `sandjaie/unitsync-aws-infra`:

1. Go to **Settings -> Environments**.
2. Create environment `staging`.
3. Add environment variable `AWS_ROLE_ARN` = staging `role_arn` from above.

Defer the `production` GitHub environment until production OIDC is applied (see section 4).

## 3) Workflow contract (staging)

Per GitHub Actions OIDC docs, deployment jobs must request an OIDC token and target the environment:

```yaml
permissions:
  id-token: write
  contents: read

jobs:
  deploy:
    runs-on: ubuntu-latest
    environment: staging
    steps:
      - uses: actions/checkout@v4
      - uses: aws-actions/configure-aws-credentials@v4
        with:
          role-to-assume: ${{ vars.AWS_ROLE_ARN }}
          aws-region: ap-south-1
```

The staging AWS trust policy requires:

- `aud = sts.amazonaws.com`
- `sub = repo:sandjaie/unitsync-aws-infra:environment:staging`

Only jobs bound to the `staging` GitHub Environment can assume the staging role.

## 4) Production (deferred)

Production resources are apply-deferred per AGENTS.md. Do not run these steps while focusing on staging.

When production CI/CD is intentionally approved:

```bash
cd envs/production/github-oidc
AWS_PROFILE=unitsync-production-admin terragrunt init
AWS_PROFILE=unitsync-production-admin terragrunt plan
AWS_PROFILE=unitsync-production-admin terragrunt apply
```

Then create the GitHub `production` environment, set `AWS_ROLE_ARN` to the production role ARN, and enable **Required reviewers**.

## References

- [GitHub Actions OIDC in AWS](https://docs.github.com/en/actions/how-tos/secure-your-work/security-harden-deployments/oidc-in-aws)
- [GitHub OIDC token permissions](https://docs.github.com/en/actions/reference/openid-connect-reference)
