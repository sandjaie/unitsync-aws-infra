# UnitSync AWS Infra Agent Guide

This repository manages UnitSync AWS infrastructure with OpenTofu and Terragrunt.

Read this file before making changes. Use the deeper project notes in `.agents/` when the task touches architecture, Terragrunt layout, AWS accounts, validation, or release flow.

## Source Of Truth

- Architecture plan: `docs/design/aws-infra-plan.md`
- Account model: `docs/design/aws-account-foundation.md`
- Component inventory: `docs/design/aws-component-inventory.md`
- Naming conventions: `docs/design/naming-conventions.md`
- Cost plan: `docs/design/aws-cost-plan.md`
- Implementation runbook: `docs/guides/aws-architecture-implementation-guide.md`
- Docs-site runbook: `docs/guides/docs-site-aws-implementation-guide.md`

## Required Agent Behavior

- Preserve the current architecture unless the user explicitly changes it.
- Do not apply production resources unless the user explicitly approves a production apply.
- Use the project AWS MCP servers when AWS-specific context, best-practice guidance, service knowledge, or read-only AWS investigation is useful.
- Do not run destructive commands such as `git reset --hard`, `git checkout --`, or forced pushes unless the user explicitly asks.
- Do not commit generated artifacts from `.terraform/`, `.terragrunt-cache/`, `*.tfstate`, `*.tfplan`, or local `*.tfvars`.
- Keep production scaffolded, but apply-deferred.
- Use small, focused changes that match the existing wrapper/module pattern.
- Prefer `rg` for search.
- Use `apply_patch` for manual edits.

## Current Architecture Decisions

- IaC engine: OpenTofu.
- Orchestration: Terragrunt.
- AWS region: `ap-south-1`.
- CloudFront ACM certificate region: `us-east-1`.
- Environments: `staging` -> `stg`, `production` -> `prod`.
- Shared infrastructure slug: `shared`.
- Project prefix: `us`.
- Naming pattern: `us-<env>-<region>-<resource>-<purpose>-<scope>-<nn>`.
- State backend: S3 with OpenTofu S3-native `use_lockfile = true`; do not use Terraform CLI against this state.
- Route 53 hosted zone ownership: shared account.
- ECR ownership: one shared registry in `envs/shared/registry`, consumed by staging and production.
- Staging Fargate placement: public app subnets with `assign_public_ip = true`, no NAT Gateway.
- Production Fargate placement: private app subnets with NAT Gateway egress by default.

## Repository Layout

```text
bootstrap/      # one-time state bucket and GitHub OIDC plan role per account
modules/        # atomic repo-owned modules
wrappers/       # composed stack modules consumed by Terragrunt
envs/shared/    # shared resources, currently ECR registry
envs/staging/   # first apply target
envs/production/# scaffolded, apply only after explicit approval
root.hcl        # shared Terragrunt backend/provider/version generation
```

## Stack Order

```text
shared/registry -> network -> certificates -> postgres -> cache -> storage -> messaging -> app-config -> ingress -> backend-service -> frontend-cac -> frontend-platform -> frontend-docs -> observability
```

## Wrapper Source Paths

In wrapper modules, use `${path.module}` anchored module sources:

```hcl
source = "${path.module}/../../modules/<module-name>"
```

Do not use bare `../../modules/...` paths in wrappers. The OpenTofu language server may resolve them unreliably and show false missing-variable errors.

## Current Documentation Lookup Rule

This project has AWS MCP servers configured. Prefer AWS MCP tools for AWS-specific project context, AWS best-practice guidance, and read-only cloud investigation when those tools are available.

Use `tool_search` to discover available AWS MCP tools. Do not call generic MCP resource listing directly for discovery.

Use the `ctx7` CLI whenever the task asks about a library, framework, SDK, API, CLI tool, or cloud service and AWS MCP does not provide the needed current documentation.

1. Resolve the library first:
   `npx ctx7@latest library "<official name>" "<full user question>"`
2. Fetch docs from the selected library ID:
   `npx ctx7@latest docs <libraryId> "<full user question>"`
3. Use those docs in the answer or implementation.

Do not include secrets, account IDs, API keys, passwords, or credentials in documentation queries.

See `.agents/aws-mcp.md` for MCP usage rules.

## Validation Commands

Run relevant checks before finishing infrastructure edits:

```bash
tofu fmt -check -recursive
terragrunt hcl format --check
terragrunt hcl validate
tflint --recursive --config .tflint.hcl
trivy config --exit-code 1 --severity HIGH,CRITICAL --skip-dirs .terraform --skip-dirs .terragrunt-cache .
```

For wrapper/module contract changes, also validate modules:

```bash
for d in bootstrap modules/* wrappers/*; do
  if [ -d "$d" ]; then
    tofu -chdir="$d" init -backend=false >/tmp/unitsync-tofu-init.log
    tofu -chdir="$d" validate
  fi
done
```

Clean generated local files after validation:

```bash
find . -type d -name .terraform -prune -exec rm -rf {} +
find . -path './bootstrap/.terraform.lock.hcl' -prune -o -name .terraform.lock.hcl -type f -exec rm -f {} +
find . -type d -name .terragrunt-cache -prune -exec rm -rf {} +
```
