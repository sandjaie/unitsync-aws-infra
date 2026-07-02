# GitHub Actions OIDC and Environments

This guide completes the CI/CD trust setup for UnitSync AWS infrastructure:

- AWS-side OIDC trust and IAM role per account (`envs/staging/github-oidc`, `envs/production/github-oidc`)
- GitHub-side Environments (`staging`, `production`) with production approval gate

## 1) Apply AWS stacks

### Staging

```bash
cd envs/staging/github-oidc
AWS_PROFILE=unitsync-staging-admin terragrunt init
AWS_PROFILE=unitsync-staging-admin terragrunt plan
AWS_PROFILE=unitsync-staging-admin terragrunt apply
```

### Production (plan now, apply only after explicit approval)

Production resources are apply-deferred per AGENTS.md. Plan and review first; apply only when production infrastructure work is intentionally approved.

```bash
cd envs/production/github-oidc
AWS_PROFILE=unitsync-production-admin terragrunt init
AWS_PROFILE=unitsync-production-admin terragrunt plan

# Stop here until production apply is explicitly approved, then:
AWS_PROFILE=unitsync-production-admin terragrunt apply
```

Collect role ARNs:

```bash
cd envs/staging/github-oidc && AWS_PROFILE=unitsync-staging-admin terragrunt output -raw role_arn
cd ../../production/github-oidc && AWS_PROFILE=unitsync-production-admin terragrunt output -raw role_arn
```

## 2) Configure GitHub Environments

In `sandjaie/unitsync-aws-infra`:

1. Go to **Settings -> Environments**.
2. Create environment `staging`.
3. Create environment `production`.
4. For `production`, enable **Required reviewers** and add at least one approver.

Add environment variables (or secrets) for role ARNs:

- `AWS_ROLE_ARN` in `staging` = staging `role_arn`
- `AWS_ROLE_ARN` in `production` = production `role_arn`

## 3) Workflow contract

Per GitHub Actions OIDC docs, deployment jobs must request an OIDC token and target the environment:

```yaml
permissions:
  id-token: write
  contents: read

jobs:
  deploy:
    runs-on: ubuntu-latest
    environment: production # or staging
    steps:
      - uses: actions/checkout@v4
      - uses: aws-actions/configure-aws-credentials@v4
        with:
          role-to-assume: ${{ vars.AWS_ROLE_ARN }}
          aws-region: ap-south-1
```

The AWS trust policy in this repository requires:

- `aud = sts.amazonaws.com`
- `sub = repo:sandjaie/unitsync-aws-infra:environment:<staging|production>`

So only jobs bound to the matching GitHub Environment can assume the corresponding role.

## References

- [GitHub Actions OIDC in AWS](https://docs.github.com/en/actions/how-tos/secure-your-work/security-harden-deployments/oidc-in-aws)
- [GitHub OIDC token permissions](https://docs.github.com/en/actions/reference/openid-connect-reference)
