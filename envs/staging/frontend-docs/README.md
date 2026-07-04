# frontend-docs (staging)

S3 origin and CloudFront distribution for the docs site (`docs-site.stg.unitsync.one`).

Publishes the `docs-site.stg.unitsync.one` A alias in the shared-account Route 53 hosted zone. Requires `unitsync-shared-admin` profile access on apply.

<!-- BEGIN_STACK_DOCS -->
## Depends on

- `staging/certificates` — `docs_certificate_arn`

## Downstream

`github-oidc-app-deploy`.

## Outputs

| Output | Description |
| --- | --- |
| `bucket_name` | Docs site bucket name. |
| `cloudfront_domain_name` | Docs site CloudFront domain name. |
| `cloudfront_hosted_zone_id` | Docs site CloudFront hosted zone ID for Route 53 alias records. |
| `distribution_arn` | Docs site CloudFront distribution ARN. |
| `distribution_id` | Docs site CloudFront distribution ID. |
| `dns_target` | Docs site DNS alias published (or intended) in the shared hosted zone. |

## Apply

```bash
cd envs/staging/frontend-docs
terragrunt plan
terragrunt apply
```

## Live values

```bash
terragrunt output
```

Do not commit output snapshots. See [aws-architecture-implementation-guide.md](../../../docs/guides/aws-architecture-implementation-guide.md).
<!-- END_STACK_DOCS -->
