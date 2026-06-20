# Bootstrap

This stack is applied once per infrastructure account from local state. It creates the S3 state bucket and a GitHub OIDC plan role.

Do not run this until the AWS account/profile is selected intentionally.

```bash
cd bootstrap
tofu init
tofu plan -var-file=staging.tfvars.example
tofu apply -var-file=staging.tfvars.example
```

Run the same bootstrap flow in the production account before production planning:

```bash
tofu plan -var-file=production.tfvars.example
tofu apply -var-file=production.tfvars.example
```

Run the same bootstrap flow in the shared account before applying shared resources such as ECR:

```bash
tofu plan -var-file=shared.tfvars.example
tofu apply -var-file=shared.tfvars.example
```

The committed `*.tfvars.example` files contain only non-secret account bootstrap values. Keep real `*.tfvars` files local if you create overrides.

After the bucket exists, add a backend block for this bootstrap stack and migrate its state:

```bash
tofu init -migrate-state
```

Environment stacks use Terragrunt-generated S3 backend config from `root.hcl`.
