# certificates (staging)

ACM certificates for the API ALB (`ap-south-1`) and CloudFront frontends (`us-east-1`).

Domains from `env.hcl`: `api.stg.unitsync.one`, `*.stg.unitsync.one`, `platform.stg.unitsync.one`, `docs.stg.unitsync.one`.

DNS validation records must be published in the **shared-account** Route 53 hosted zone using `certificate_validation_options` after apply.

<!-- BEGIN_STACK_DOCS -->
## Depends on

None.

## Downstream

`frontend-cac`, `frontend-docs`, `frontend-platform`, `ingress`.

## Outputs

| Output | Description |
| --- | --- |
| `admin_certificate_arn` | ACM certificate ARN in us-east-1 for the Platform Admin CloudFront distribution. |
| `api_certificate_arn` | ACM certificate ARN for the API ALB listener. |
| `cac_certificate_arn` | ACM certificate ARN in us-east-1 for the CAC CloudFront distribution. |
| `certificate_validation_options` | DNS validation records for each certificate, to be published in the shared hosted zone. |
| `docs_certificate_arn` | ACM certificate ARN in us-east-1 for the docs CloudFront distribution. |

## Apply

```bash
cd envs/staging/certificates
terragrunt plan
terragrunt apply
```

## Live values

```bash
terragrunt output
```

Do not commit output snapshots. See [aws-architecture-implementation-guide.md](../../../docs/guides/aws-architecture-implementation-guide.md).
<!-- END_STACK_DOCS -->
