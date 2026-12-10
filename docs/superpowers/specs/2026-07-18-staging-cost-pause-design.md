# Staging soft cost-pause script

**Status:** Approved for implementation after user review of this spec  
**Date:** 2026-07-18  
**Approach:** Option A — soft pause (ECS scale-to-zero + RDS stop)

## Problem

Staging is not used continuously. Always-on Fargate and RDS still bill when idle. Operators need a single, env-aware script to pause and resume the expensive *runtime* pieces without Terragrunt destroy/apply, while keeping ALB, ElastiCache, DNS, and shared registry intact.

## Goals

- One master script: pause / resume / status for a named environment.
- Understand UnitSync accounts, SSO profiles, and naming conventions.
- Auth via `aws sso login --profile <profile>` and `AWS_PROFILE=<profile> aws …`.
- Interactive prompts where confirmation or choice matters.
- Readable terminal UX (clear sections, status colors, summary tables).
- No Terraform state mutations in v1.

## Non-goals (v1)

- Destroy or recreate ElastiCache, ALB, network, certificates, or shared stacks.
- Production pause (hard refuse).
- Changing ECS module `desired_count >= 1` validation.
- Hibernation / selective Terragrunt destroy (future Option B).
- Scheduling automatic re-pause after RDS’s 7-day auto-start.

## Account and profile model

| `--env` | Account ID | Default profile | Soft-pause |
| --- | --- | --- | --- |
| `staging` | `333333333333` | `unitsync-staging-admin` | Supported |
| `production` | `444444444444` | `unitsync-production-admin` | Refused |
| `shared` | `222222222222` | `unitsync-shared-admin` | Refused (nothing to pause) |
| `management` | `111111111111` | `unitsync-management-admin` | Refused |

Profile overrides (optional):

- `STAGING_PROFILE` when `--env staging`
- Or `AWS_PROFILE` if set and no env-specific override

Every AWS call runs as:

```bash
AWS_PROFILE="<resolved-profile>" aws …
```

After STS identity check, the script verifies `Account` equals the expected account ID for `--env`. Mismatch → abort.

## Resource resolution (staging)

Derived from `name_prefix = us-stg-ap-south-1`:

| Resource | Name |
| --- | --- |
| ECS cluster | `us-stg-ap-south-1-ecs-cluster-main-reg-01` |
| ECS service | `us-stg-ap-south-1-ecs-service-backend-api-reg-01` |
| RDS instance | `us-stg-ap-south-1-rds-postgres-core-reg-01` |
| Region | `ap-south-1` |

Script may optionally confirm resources exist via `describe-*` before acting. Missing resources → clear error, non-zero exit.

## CLI surface

```text
scripts/env-cost-pause.sh <command> [options]

Commands:
  down      Pause runtime cost drivers (ECS → 0, stop RDS)
  up        Resume (start RDS, wait available, ECS → 1)
  status    Show current pause/resume state
  help      Show help

Options:
  --env <name>     Environment (default: interactive picker if omitted)
  --profile <name> Override AWS profile for that env
  --yes, -y        Skip confirmation prompts (CI / scripting)
  --no-color       Disable ANSI colors
```

Interactive entry (when TTY and flags omitted):

1. If no command → prompt: `down` / `up` / `status`.
2. If no `--env` → prompt: only `staging` enabled; others shown as disabled with reason.
3. Before `down` / `up` → confirmation summary (skip with `--yes`).

Non-interactive (piped / `--yes`): require explicit `--env` and command; no prompts.

## Operations

### `down`

1. Resolve profile + verify SSO session (`sts get-caller-identity`). If expired/unauthenticated → print exact `aws sso login --profile <profile>` and exit 1.
2. Verify account ID.
3. Show planned actions + current status snapshot; confirm unless `--yes`.
4. `ecs update-service --desired-count 0` (force-new-deployment not required).
5. Wait until running count is 0 (timeout with progress).
6. `rds stop-db-instance` if status is `available`; if already `stopped` / `stopping`, treat as success/no-op with message.
7. Print final status panel.

### `up`

1. Same auth / account checks.
2. Confirm unless `--yes`.
3. `rds start-db-instance` if `stopped`; if `available`, no-op.
4. Wait until RDS `available` (spinner / elapsed time).
5. `ecs update-service --desired-count 1`.
6. Wait until running count ≥ 1 (or timeout with guidance).
7. Print final status panel + reminder that ALB/cache were never paused.

### `status`

No mutations. Print a readable panel:

- Environment, account, profile, region
- ECS: desired / running / pending
- RDS: status (and whether stop/start is in progress)
- Effective mode: `RUNNING` | `PAUSED` | `PARTIAL` | `TRANSITIONING`
- Caveats when paused (RDS 7-day auto-start; Terragrunt apply may scale ECS back)

## Terminal UX

### Style

- Prefer plain UTF-8 box drawing / section headers over emoji.
- Colors when stdout is a TTY and `--no-color` unset: green = ok/running, yellow = transitioning/partial, red = error, dim = secondary.
- Detect `NO_COLOR` env and honor it.
- Width-friendly: wrap or truncate long ARNs; show short resource names by default.

### Layout (example shape)

```text
────────────────────────────────────────────────────────
 UnitSync cost pause · staging
────────────────────────────────────────────────────────
 Account   333333333333
 Profile   unitsync-staging-admin
 Region    ap-south-1
 Mode      PAUSED

 Resource                         State
 ───────────────────────────────  ──────────────
 ECS …-backend-api-reg-01         desired=0  running=0
 RDS …-rds-postgres-core-reg-01   stopped

 Still billing: ALB · ElastiCache · CloudFront · S3
────────────────────────────────────────────────────────
```

### Interactive prompts

- Use simple numbered menus or `read -r` with default highlighted in brackets.
- Confirmation shows the action verb in bold/uppercase, e.g. `Proceed with DOWN? [y/N]`.
- Abort on `n` / empty default for destructive-ish `down`.
- `up` default can be `[Y/n]` after showing that RDS start may take several minutes.

### Progress

- Poll every few seconds with a single updating status line (or one line per poll if not a TTY).
- On timeout: leave resources as-is, print what completed, exit non-zero with retry hint.

## Auth UX

On expired SSO:

```text
SSO session expired for profile unitsync-staging-admin.

Run:
  aws sso login --profile unitsync-staging-admin

Then re-run:
  ./scripts/env-cost-pause.sh down --env staging
```

Optional: if TTY, ask `Login now? [Y/n]` and run `aws sso login --profile …` interactively, then retry identity check once.

## Guardrails and caveats (must appear in `help` and `status` when relevant)

1. Soft pause does **not** stop ALB or ElastiCache billing.
2. Stopped RDS instances **auto-restart after 7 days**; re-run `down` if still idle.
3. Pause is **outside Terraform**. A later `terragrunt apply` on `backend-service` will restore `desired_count` to the module default (≥ 1).
4. Staging workers/cron inside the backend task are offline while paused.
5. Production is refused in v1.

## Implementation notes

- Language: bash (`set -euo pipefail`), consistent with existing `scripts/*.sh`.
- Dependencies: AWS CLI v2, optional color via `tput` / ANSI escapes; no required `jq` for v1 core path (use if already simplifying JSON parse).
- Location: `scripts/env-cost-pause.sh`, executable bit set.
- Docs: short usage section in `envs/staging/README.md` and script `--help`.
- Do not commit secrets or account-specific temporary state files.

## Testing (manual)

1. `status` on live staging (expect RUNNING or current state).
2. `down --env staging` with confirmation; verify ECS 0 + RDS stopped.
3. `status` shows PAUSED.
4. `up --env staging`; verify RDS available + ECS running ≥ 1.
5. Expired SSO path: unset/expired session → clear login instructions.
6. `down --env production` → refused.
7. `--yes` path runs without prompts.

## Future (out of scope)

- `hibernate` / `wake` (destroy ElastiCache ± ALB).
- EventBridge / Instance Scheduler for RDS 7-day re-stop.
- Terragrunt-native `desired_count = 0` pause flag.
