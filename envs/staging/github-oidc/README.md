# github-oidc (staging)

Terragrunt stack.

<!-- BEGIN_STACK_DOCS -->
## Depends on

None.

## Downstream

None within this environment.

## Outputs

| Output | Description |
| --- | --- |
| `github_oidc_provider_arn` | IAM OIDC provider ARN for GitHub Actions. |
| `role_arn` | IAM role ARN for GitHub Actions. |
| `role_name` | IAM role name for GitHub Actions. |

## Apply

```bash
cd envs/staging/github-oidc
terragrunt plan
terragrunt apply
```

## Live values

```bash
terragrunt output
```

Do not commit output snapshots. See [aws-architecture-implementation-guide.md](../../../docs/guides/aws-architecture-implementation-guide.md).
<!-- END_STACK_DOCS -->
