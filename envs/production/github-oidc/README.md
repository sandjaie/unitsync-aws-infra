# github-oidc (production)

GitHub Actions OIDC provider and CI/CD assume-role for the production account.

This stack creates an IAM role trusted by `token.actions.githubusercontent.com` with a `sub` condition scoped to the `sandjaie/unitsync-aws-infra` repository and GitHub Environment `production`.

<!-- BEGIN_STACK_DOCS -->
## Depends on

None.

## Downstream

GitHub Actions deploy jobs targeting the `production` environment.

## Outputs

| Output | Description |
| --- | --- |
| `github_oidc_provider_arn` | IAM OIDC provider ARN for GitHub Actions. |
| `role_arn` | IAM role ARN for GitHub Actions. |
| `role_name` | IAM role name for GitHub Actions. |

## Apply

```bash
cd envs/production/github-oidc
AWS_PROFILE=unitsync-production-admin terragrunt init
AWS_PROFILE=unitsync-production-admin terragrunt plan

# Apply only after explicit production approval:
AWS_PROFILE=unitsync-production-admin terragrunt apply
```

## Live values

```bash
terragrunt output
```

Production apply is manual and approval-gated; do not apply without explicit approval.
<!-- END_STACK_DOCS -->
