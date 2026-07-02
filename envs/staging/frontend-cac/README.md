# frontend-cac (staging)

S3 origin and CloudFront distribution for multi-tenant CAC SPAs (`*.stg.unitsync.one`).

Shared-account Route 53 stack consumes `dns_target` when implemented. Until then, publish DNS manually from outputs.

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
| `dns_target` | DNS target that the shared-account DNS stack should publish. |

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
