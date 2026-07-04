# frontend-platform (staging)

S3 origin and CloudFront distribution for the platform admin portal (`platform.stg.unitsync.one`).

Publishes the `platform.stg.unitsync.one` A alias in the shared-account Route 53 hosted zone. Requires `unitsync-shared-admin` profile access on apply.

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
| `dns_target` | Platform admin DNS alias published (or intended) in the shared hosted zone. |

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
