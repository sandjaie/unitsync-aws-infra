## Summary

<!-- What changed and why (1–3 bullets). Link design docs or core handoff decisions when relevant. -->

-

## Scope

<!-- Check all that apply and name specific stacks/modules in the bullets below. -->

- [ ] `modules/` (atomic module)
- [ ] `wrappers/` (composed stack module)
- [ ] `envs/staging/` Terragrunt stack(s)
- [ ] `envs/production/` Terragrunt stack(s)
- [ ] `envs/shared/` Terragrunt stack(s)
- [ ] `bootstrap/`
- [ ] `docs/` or `scripts/`
- [ ] Other: <!-- e.g. pre-commit, CI -->

**Stacks / modules touched:**

```text
<!-- e.g. app-config, backend-service, modules/ecs-service -->
```

**AWS account(s):** <!-- shared | staging | production | none (docs-only) -->

## Design alignment

<!-- Link or cite decisions when the contract changes (runtime secrets, SSM keys, DNS, etc.). -->

- [ ] No architecture change, or change is intentional and documented
- [ ] Updated `docs/design/aws-staging-decisions.md` (if staging/runtime contract changed)
- [ ] Updated other design/runbook docs: <!-- path or N/A -->

## Production guardrail

- [ ] **Staging / shared only** — no production apply implied
- [ ] Production scaffold changed but **apply-deferred** (code/plan only; no prod apply in this PR)
- [ ] Production apply intended — **requires explicit approval** (describe rollout plan below)

## Validation

<!-- Paste command output summaries or check off what you ran. See `AGENTS.md`. -->

- [ ] `tofu fmt -check -recursive`
- [ ] `terragrunt hcl format --check`
- [ ] `terragrunt hcl validate`
- [ ] `tflint --recursive --config .tflint.hcl`
- [ ] `trivy config --exit-code 1 --severity HIGH,CRITICAL --skip-dirs .terraform --skip-dirs .terragrunt-cache .`
- [ ] Module/wrapper `tofu validate` (if contract changed)
- [ ] `terragrunt plan` for affected stack(s) with **fresh source** (`rm -rf .terragrunt-cache && terragrunt init -source-update`)

**Plan notes:** <!-- unexpected destroys, state moves, manual steps, operator SSM/secret values -->

## Apply / rollout

<!-- For infra PRs: order matters. See stack order in `AGENTS.md`. -->

```text
<!-- e.g. app-config -> backend-service; Flyway migrate before backend traffic (G5) -->
```

**Post-apply operator steps:** <!-- secret values, DNS records, image tags, cache bust, etc. -->

## Test plan

- [ ] <!-- e.g. terragrunt plan shows expected SSM param add/remove -->
- [ ] <!-- e.g. smoke-test /healthz after backend-service apply -->
- [ ] <!-- N/A for docs-only -->
