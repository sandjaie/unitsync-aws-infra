# storage (staging)

S3 buckets for media, bulk uploads, and generated reports.

<!-- BEGIN_STACK_DOCS -->
## Depends on

None.

## Downstream

`backend-service`.

## Outputs

| Output | Description |
| --- | --- |
| `media_bucket_name` | S3 bucket name for media objects. |
| `reports_bucket_name` | S3 bucket name for generated reports. |
| `uploads_bucket_name` | S3 bucket name for bulk upload objects. |

## Apply

```bash
cd envs/staging/storage
terragrunt plan
terragrunt apply
```

## Live values

```bash
terragrunt output
```

Do not commit output snapshots. See [aws-architecture-implementation-guide.md](../../../docs/guides/aws-architecture-implementation-guide.md).
<!-- END_STACK_DOCS -->
