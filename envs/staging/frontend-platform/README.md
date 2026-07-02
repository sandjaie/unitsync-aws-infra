# frontend-platform (staging)

S3 origin and CloudFront distribution for the platform admin portal (`platform.stg.unitsync.one`).

Shared-account Route 53 stack consumes `dns_target` when implemented. Until then, publish DNS manually from outputs.

<!-- BEGIN_STACK_DOCS -->
## Depends on

- `staging/certificates` — `admin_certificate_arn`

## Downstream

`github-oidc-app-deploy`.

## Outputs

| Output | Description |
| --- | --- |
| `bucket_name` | Platform admin SPA bucket name. |
| `cloudfront_domain_name` | Platform admin CloudFront domain name. |
| `cloudfront_hosted_zone_id` | Platform admin CloudFront hosted zone ID for Route 53 alias records. |
| `distribution_arn` | Platform admin CloudFront distribution ARN. |
| `distribution_id` | Platform admin CloudFront distribution ID. |
| `dns_target` | DNS target that the shared-account DNS stack should publish. |

## Apply

```bash
cd envs/staging/frontend-platform
terragrunt plan
terragrunt apply
```

## Live values

```bash
terragrunt output
```

Do not commit output snapshots. See [aws-architecture-implementation-guide.md](../../../docs/guides/aws-architecture-implementation-guide.md).
<!-- END_STACK_DOCS -->
