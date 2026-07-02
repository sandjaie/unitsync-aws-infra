# frontend-docs (staging)

S3 origin and CloudFront distribution for the docs site (`docs-site.stg.unitsync.one`).

Shared-account Route 53 stack consumes `dns_target` when implemented. Until then, publish DNS manually from outputs.

<!-- BEGIN_STACK_DOCS -->
## Depends on

- `staging/certificates` — `docs_certificate_arn`

## Downstream

None within this environment.

## Outputs

| Output | Description |
| --- | --- |
| `bucket_name` | Docs site bucket name. |
| `cloudfront_domain_name` | Docs site CloudFront domain name. |
| `cloudfront_hosted_zone_id` | Docs site CloudFront hosted zone ID for Route 53 alias records. |
| `dns_target` | DNS target that the shared-account DNS stack should publish. |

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
