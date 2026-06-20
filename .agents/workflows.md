# Agent Workflows

## Before Editing

1. Read `AGENTS.md`.
2. Check `git status --short`.
3. Read the relevant docs under `docs/`.
4. Search with `rg` before changing module contracts.
5. For AWS-specific questions, use AWS MCP tools when available.
6. For OpenTofu/Terragrunt/provider/library questions, fetch current docs with `ctx7`.

## AWS MCP Workflow

1. Use `tool_search` to discover available AWS MCP tools.
2. Prefer read-only MCP operations unless the user explicitly requests mutation.
3. Use AWS MCP for AWS service guidance, best practices, and live-state investigation.
4. Use `ctx7` when MCP does not cover the needed public documentation.
5. Never use MCP to apply production changes without explicit approval.

## Adding Or Changing A Stack

1. Update or add an atomic module under `modules/`.
2. Add a wrapper under `wrappers/`.
3. Use `${path.module}/../../modules/<module>` in wrapper `source`.
4. Add Terragrunt units under the right environment folder.
5. Keep shared resources in `envs/shared`, not under staging or production.
6. Add dependency blocks only where the downstream stack needs real outputs.
7. Add mock outputs only for scaffold validation.
8. Update docs and the implementation guide in the same change.

## Dependency Rules

- `backend-service` consumes outputs from `network`, `shared/registry`, `messaging`, `app-config`, `ingress`, `postgres`, `cache`, and `storage`.
- `observability` consumes outputs from `backend-service` and `ingress`.
- Frontend stacks consume certificate outputs, but DNS records remain shared-account responsibility.
- Certificates require shared DNS to publish ACM validation records.
- Network outputs must be implemented alongside resources; downstream stacks depend on real subnet and security group IDs.

## Validation Workflow

Run formatting:

```bash
tofu fmt -recursive
terragrunt hcl format
```

Run checks:

```bash
tofu fmt -check -recursive
terragrunt hcl format --check
terragrunt hcl validate
tflint --recursive --config .tflint.hcl
trivy config --exit-code 1 --severity HIGH,CRITICAL --skip-dirs .terraform --skip-dirs .terragrunt-cache .
```

Validate wrappers and modules after contract changes:

```bash
for d in bootstrap modules/* wrappers/*; do
  if [ -d "$d" ]; then
    tofu -chdir="$d" init -backend=false >/tmp/unitsync-tofu-init.log
    tofu -chdir="$d" validate
  fi
done
```

Expected scaffold warnings:

- `terragrunt hcl validate` may warn that dependency configs have no outputs and mock outputs are being used. This is acceptable while modules are still scaffold contracts.

Cleanup:

```bash
find . -type d -name .terraform -prune -exec rm -rf {} +
find . -path './bootstrap/.terraform.lock.hcl' -prune -o -name .terraform.lock.hcl -type f -exec rm -f {} +
find . -type d -name .terragrunt-cache -prune -exec rm -rf {} +
```

## Git Workflow

- Default branch is `main`.
- Commit directly to the current branch only when the user asks.
- Keep commits focused and explain validation results.
- Before committing, verify `git status --short` has no generated artifacts.
- Do not create or maintain separate default branches for infrastructure.

## Apply Workflow

Do not run `terragrunt apply` unless the user explicitly asks.

Apply order when approved:

```text
shared/registry -> network -> certificates -> postgres -> cache -> storage -> messaging -> app-config -> ingress -> backend-service -> frontend-cac -> frontend-platform -> frontend-docs -> observability
```

Production apply requires explicit approval even if staging has already been applied.
