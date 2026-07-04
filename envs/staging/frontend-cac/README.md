# frontend-cac (staging)

S3 origin and CloudFront distribution for multi-tenant CAC SPAs (`*.stg.unitsync.one`).

Publishes the `*.stg.unitsync.one` A alias in the shared-account Route 53 hosted zone. Requires `unitsync-shared-admin` profile access on apply.

<!-- BEGIN_STACK_DOCS -->
## Depends on

- `staging/certificates` — `cac_certificate_arn`

## Downstream

`github-oidc-app-deploy`.

## Outputs

| Output | Description |
| --- | --- |
| `bucket_name` | CAC SPA bucket name. |
| `cloudfront_domain_name` | CAC CloudFront domain name. |
| `cloudfront_hosted_zone_id` | CAC CloudFront hosted zone ID for Route 53 alias records. |
| `distribution_arn` | CAC CloudFront distribution ARN. |
| `distribution_id` | CAC CloudFront distribution ID. |
| `dns_target` | CAC DNS alias published (or intended) in the shared hosted zone. |

## Apply

```bash
cd envs/staging/frontend-cac
terragrunt plan
terragrunt apply
```

## Live values

```bash
terragrunt output
```

Do not commit output snapshots. See [aws-architecture-implementation-guide.md](../../../docs/guides/aws-architecture-implementation-guide.md).
<!-- END_STACK_DOCS -->
