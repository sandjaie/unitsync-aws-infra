# Staging Soft Cost-Pause Script Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ship `scripts/env-cost-pause.sh` to soft-pause and resume staging ECS + RDS with SSO-aware profiles and readable interactive CLI UX.

**Architecture:** Single bash script with env registry (account/profile/resource names), AWS CLI v2 calls under `AWS_PROFILE`, TTY-aware prompts/colors, and `down` / `up` / `status` commands. No Terraform mutations.

**Tech Stack:** bash (`set -euo pipefail`), AWS CLI v2, ANSI/`tput` colors when TTY.

## Global Constraints

- Soft pause only: ECS desired count 0 + RDS stop; leave ALB/ElastiCache/shared alone.
- Staging only in v1; production/shared/management refused.
- Profiles: default `unitsync-staging-admin`; always `AWS_PROFILE=… aws …`.
- Resources: `us-stg-ap-south-1-ecs-cluster-main-reg-01`, `…-ecs-service-backend-api-reg-01`, `…-rds-postgres-core-reg-01`, region `ap-south-1`.
- Honor `--yes`, `--no-color`, `NO_COLOR`.
- Spec: `docs/superpowers/specs/2026-07-18-staging-cost-pause-design.md`.

---

### Task 1: Core script skeleton + env registry + help

**Files:**
- Create: `scripts/env-cost-pause.sh`

**Produces:** executable script with usage, env table, argument parsing, color helpers, refuse non-staging.

- [x] **Step 1:** Create executable bash script with `set -euo pipefail`, `usage`/`help`, command/`--env`/`--profile`/`--yes`/`--no-color` parsing.
- [x] **Step 2:** Embed env registry (staging supported; others refuse with reason). Resolve profile from `--profile`, `STAGING_PROFILE`, or default.
- [x] **Step 3:** Add color/TTY helpers (`is_tty`, `c_green`, etc.) honoring `--no-color`/`NO_COLOR`.
- [x] **Step 4:** `chmod +x` and verify `./scripts/env-cost-pause.sh help` prints readable help.

### Task 2: Auth, status panel, interactive menus

**Files:**
- Modify: `scripts/env-cost-pause.sh`

**Produces:** `ensure_auth`, `print_status_panel`, interactive command/env pickers, confirmations.

- [x] **Step 1:** Implement `aws_cli` wrapper and `ensure_auth` (STS + account ID check; SSO login hint; optional interactive `aws sso login`).
- [x] **Step 2:** Implement ECS/RDS describe helpers and mode computation (`RUNNING`/`PAUSED`/`PARTIAL`/`TRANSITIONING`).
- [x] **Step 3:** Implement status panel layout from the spec.
- [x] **Step 4:** Interactive prompts when TTY and args omitted; `--yes` skips confirms; non-TTY requires explicit command+env.

### Task 3: `down` / `up` operations + docs

**Files:**
- Modify: `scripts/env-cost-pause.sh`
- Modify: `envs/staging/README.md`

**Produces:** working pause/resume with waits; staging README usage section.

- [x] **Step 1:** Implement `down` (confirm → ECS 0 → wait running 0 → stop RDS → status).
- [x] **Step 2:** Implement `up` (confirm → start RDS → wait available → ECS 1 → wait running ≥ 1 → status).
- [x] **Step 3:** Add short “Cost pause” section to `envs/staging/README.md` linking the script and caveats.
- [x] **Step 4:** Manual smoke: `help`, `status --env staging` (or dry refuse paths), `down --env production` refuses.
- [ ] **Step 5:** Commit.

## Manual verification

```bash
./scripts/env-cost-pause.sh help
./scripts/env-cost-pause.sh down --env production   # refuse
aws sso login --profile unitsync-staging-admin
./scripts/env-cost-pause.sh status --env staging
# optional live: down / up with confirmation
```
