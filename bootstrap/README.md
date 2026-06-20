# Bootstrap

This stack is applied once from local state. It creates the S3 state bucket and a GitHub OIDC plan role.

Do not run this until the AWS account/profile is selected intentionally.

```bash
cd bootstrap
tofu init
tofu plan
tofu apply
```

After the bucket exists, add a backend block for this bootstrap stack and migrate its state:

```bash
tofu init -migrate-state
```

Environment stacks use Terragrunt-generated S3 backend config from `root.hcl`.

