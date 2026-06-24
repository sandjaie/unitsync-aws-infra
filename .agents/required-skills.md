# Required Agent Skills

This project benefits from agents that can do the following reliably.

## Infrastructure Engineering

- OpenTofu module design and validation.
- Terragrunt unit design, dependency blocks, mock outputs, and generated backend/provider files.
- AWS account separation and cross-account access patterns.
- AWS networking: VPC, public/private subnets, route tables, IGW, NAT, security groups.
- ECS Fargate, ALB, ECR, RDS PostgreSQL, ElastiCache Valkey/Redis, S3, SQS, Secrets Manager, SSM, CloudWatch, ACM, CloudFront, Route 53.
- Cost-aware AWS design for low-traffic staging.

## Documentation Lookup

Use AWS MCP servers for AWS-specific guidance, best practices, and read-only cloud investigation when available. Discover available AWS MCP tools with `tool_search`.

Use `ctx7` for current documentation whenever the task asks about a cloud service, CLI, SDK, API, library, or framework.

Minimum command pattern:

```bash
npx ctx7@latest library "Terragrunt" "<full user question>"
npx ctx7@latest docs /gruntwork-io/terragrunt "<full user question>"
```

Select the most official/high-reputation library result.

## Codebase Navigation

- Use `rg` and `find` for file discovery.
- Read existing modules before creating new abstractions.
- Track contract changes across `modules/`, `wrappers/`, `envs/`, and `docs/`.

## Validation And Security

- OpenTofu formatting and validation.
- Terragrunt HCL formatting and validation.
- TFLint AWS/static linting.
- Trivy IaC scanning.
- Detection and cleanup of generated local files.

## Release Discipline

- Production guardrails.
- Git tagging for production module sources.
- Clear commit messages.
- No unrelated refactors in infrastructure changes.
- No destructive git operations without explicit user instruction.
