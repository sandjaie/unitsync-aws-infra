# GitHub Actions OIDC and Environments

**Status:** Staging-first implementation guide  
**Date:** 2026-07-02

This guide explains how UnitSync enables keyless CI/CD from GitHub Actions into AWS using OpenID Connect (OIDC). It covers the architecture, repository layout, trust model, operator steps, and the GitHub workflow contract.

## Why this exists

Traditional CI/CD often stores long-lived AWS access keys in GitHub Secrets. UnitSync avoids that pattern:

- GitHub Actions requests a short-lived OIDC token (`id-token: write`).
- AWS validates the token against an IAM OIDC provider.
- AWS issues temporary credentials by assuming an IAM role (`sts:AssumeRoleWithWebIdentity`).

No static `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY` pair is stored in GitHub for deploy jobs.

## Current focus

**Apply staging now. Defer production.**

| Area | Status now | When to do production |
| --- | --- | --- |
| AWS OIDC stack | Apply `envs/staging/github-oidc` | After staging CI/CD is validated and production apply is explicitly approved |
| GitHub Environment | Create `staging` with `AWS_ROLE_ARN` | Create `production` only after production OIDC is applied |
| Deploy workflows | Target `environment: staging` | Add production jobs with required reviewers |

Production stacks and Terragrunt config remain scaffolded in this repo, but production applies are apply-deferred per `AGENTS.md`.

## Architecture

```mermaid
sequenceDiagram
  participant GHA as GitHub Actions job
  participant GH as GitHub OIDC issuer
  participant AWS as AWS STS
  participant IAM as IAM role (staging account)

  GHA->>GH: Request OIDC token (id-token: write)
  GH-->>GHA: JWT with sub=repo:...:environment:staging
  GHA->>AWS: AssumeRoleWithWebIdentity(role_arn, web_identity_token)
  AWS->>AWS: Validate aud + sub against trust policy
  AWS-->>GHA: Temporary AWS credentials
  GHA->>IAM: Deploy using assumed role permissions
```

### Account placement

OIDC trust is **per workload account**, not in the shared account:

| AWS account | Account ID | OIDC stack | GitHub Environment |
| --- | --- | --- | --- |
| `unitsync-staging` | `928747699841` | `envs/staging/github-oidc` | `staging` |
| `unitsync-production` | `982503294631` | `envs/production/github-oidc` (deferred) | `production` (deferred) |

Each account gets its own:

- IAM OIDC provider for `https://token.actions.githubusercontent.com`
- IAM role trusted only by jobs from the matching GitHub Environment

The shared account (`494506752611`) hosts ECR and DNS, but not these CI/CD assume roles.

### CLI profiles

Use named AWS CLI profiles on every command. Do not rely on the default profile.

| Profile | Account | Use for OIDC setup |
| --- | --- | --- |
| `unitsync-staging-admin` | Staging (`928747699841`) | Staging OIDC plan/apply/output |
| `unitsync-production-admin` | Production (`982503294631`) | Production OIDC (deferred) |

Log in before running commands:

```bash
aws sso login --profile unitsync-staging-admin
aws sts get-caller-identity --profile unitsync-staging-admin
# Expected Account: 928747699841
```

## Repository layout

```text
modules/github-oidc-role/     # atomic module: OIDC provider + IAM role
wrappers/github-oidc/         # Terragrunt-facing wrapper
envs/staging/github-oidc/     # staging stack (apply now)
envs/production/github-oidc/  # production stack (deferred)
```

Terragrunt stack inputs (staging example from `envs/staging/github-oidc/terragrunt.hcl`):

| Input | Staging value |
| --- | --- |
| `github_org` | `sandjaie` |
| `github_repo` | `unitsync-aws-infra` |
| `github_environment` | `staging` |
| `role_name` | `us-stg-ap-south-1-iam-role-github-actions-cicd-reg-01` |

Production uses the same repo/org with `github_environment = "production"` and role name `us-prod-ap-south-1-iam-role-github-actions-cicd-reg-01`.

## What the stack creates

Module: `modules/github-oidc-role`

### Resources

1. **`aws_iam_openid_connect_provider.github_actions`**
   - URL: `https://token.actions.githubusercontent.com`
   - Audience (`client_id_list`): `sts.amazonaws.com`
   - Physical name tag: `us-<env>-ap-south-1-iam-oidc-github-actions-reg-01`

2. **`aws_iam_role.this`**
   - Trust policy allows `sts:AssumeRoleWithWebIdentity` from the OIDC provider
   - Attached managed policies: `AdministratorAccess` by default (configurable via `managed_policy_arns`)

### Trust policy conditions

The role can only be assumed when **both** conditions match:

| Claim | Required value |
| --- | --- |
| `token.actions.githubusercontent.com:aud` | `sts.amazonaws.com` |
| `token.actions.githubusercontent.com:sub` | `repo:sandjaie/unitsync-aws-infra:environment:<staging\|production>` |

This means:

- A workflow job must set `environment: staging` (or `production`) in the job definition.
- A token from a branch push without an environment binding will **not** match.
- A `staging` environment job cannot assume the `production` role, and vice versa.

### Stack outputs

| Output | Purpose |
| --- | --- |
| `role_arn` | Set as GitHub Environment variable `AWS_ROLE_ARN` |
| `role_name` | Human-readable IAM role name for console lookup |
| `github_oidc_provider_arn` | OIDC provider ARN for troubleshooting |

## Prerequisites

Before applying `envs/staging/github-oidc`:

1. Staging state backend exists (`us-tfstate-stg-ap-south-1-reg-01`).
2. `unitsync-staging-admin` profile is configured and logged in.
3. You are on the intended git revision of this repo (`git pull --ff-only origin main` or your feature branch).
4. This PR/stack is merged or you are applying from a branch that includes the `github-oidc` module.

Progress for the wider account setup is tracked in [aws-account-setup-tracker.html](aws-account-setup-tracker.html) (section 16).

## Staging setup (do now)

### 1. Plan and apply staging OIDC

```bash
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/staging/github-oidc
AWS_PROFILE=unitsync-staging-admin terragrunt init
AWS_PROFILE=unitsync-staging-admin terragrunt plan
AWS_PROFILE=unitsync-staging-admin terragrunt apply
```

Review the plan before apply. Expected creates in account `928747699841`:

- 1 IAM OIDC provider
- 1 IAM role: `us-stg-ap-south-1-iam-role-github-actions-cicd-reg-01`
- 1 managed policy attachment (`AdministratorAccess`)

### 2. Capture staging role ARN

```bash
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/staging/github-oidc
AWS_PROFILE=unitsync-staging-admin terragrunt output -raw role_arn
```

Store this ARN as a **GitHub Environment variable** (not a long-lived access key).

### 3. Configure GitHub `staging` environment

Repository: `sandjaie/unitsync-aws-infra`

1. Go to **Settings → Environments**.
2. Create environment **`staging`**.
3. Add environment variable:
   - Name: `AWS_ROLE_ARN`
   - Value: staging `role_arn` from step 2

Do **not** create the `production` environment yet unless you are also applying production OIDC.

Optional hardening for `staging` (recommended later, not required day one):

- Deployment branches: limit to `main` / `develop`
- Environment secrets protection rules as your team matures

### 4. Workflow contract

Deploy jobs must:

1. Request an OIDC token (`permissions.id-token: write`).
2. Bind to the GitHub Environment (`environment: staging`).
3. Assume the role via `aws-actions/configure-aws-credentials`.

Minimal staging example:

```yaml
name: deploy-staging

on:
  workflow_dispatch:
  push:
    branches:
      - develop

permissions:
  id-token: write   # required for OIDC
  contents: read    # required for actions/checkout

jobs:
  deploy:
    runs-on: ubuntu-latest
    environment: staging
    steps:
      - name: Checkout
        uses: actions/checkout@v4

      - name: Configure AWS credentials
        uses: aws-actions/configure-aws-credentials@v4
        with:
          role-to-assume: ${{ vars.AWS_ROLE_ARN }}
          aws-region: ap-south-1
          role-session-name: github-actions-staging

      - name: Verify caller identity
        run: aws sts get-caller-identity
```

Notes:

- `vars.AWS_ROLE_ARN` resolves from the `staging` GitHub Environment.
- `aws-region` is `ap-south-1` (primary UnitSync region).
- Replace deploy steps with your actual CI/CD commands (ECR push, ECS deploy, Terragrunt, etc.).

### 5. Verify setup

**AWS side (local):**

```bash
AWS_PROFILE=unitsync-staging-admin aws iam get-open-id-connect-provider \
  --open-id-connect-provider-arn "$(AWS_PROFILE=unitsync-staging-admin terragrunt output -raw github_oidc_provider_arn)"

AWS_PROFILE=unitsync-staging-admin aws iam get-role \
  --role-name us-stg-ap-south-1-iam-role-github-actions-cicd-reg-01
```

**Repo side (workflow files):**

This repo does not have `.github/workflows` yet. After you add a staging deploy workflow, confirm it includes OIDC permissions and environment binding:

```bash
cd /Users/sandjaieravi/infra/unitsync-aws-infra
if [ -d .github/workflows ]; then
  rg -n "id-token:\\s*write|environment:\\s*staging|configure-aws-credentials" .github/workflows
else
  echo "No .github/workflows yet — add a staging deploy workflow using section 4 before running this check."
fi
```

Until a workflow exists, AWS-side verification (above) and GitHub Environment configuration are sufficient to complete OIDC setup.

**GitHub side (after workflow is added):**

- Run the staging deploy workflow.
- Confirm `aws sts get-caller-identity` in the job shows account `928747699841`.
- Confirm the assumed role ARN matches the staging CI/CD role.

## Troubleshooting

| Symptom | Likely cause | Fix |
| --- | --- | --- |
| `Not authorized to perform sts:AssumeRoleWithWebIdentity` | Job missing `environment: staging` | Add `environment: staging` to the job |
| Same error after adding environment | `AWS_ROLE_ARN` not set on GitHub Environment | Set `AWS_ROLE_ARN` on the `staging` environment |
| `id-token permission missing` | Workflow lacks `id-token: write` | Add permissions block at workflow or job level |
| Wrong AWS account in `get-caller-identity` | Wrong `AWS_ROLE_ARN` value | Re-copy `terragrunt output -raw role_arn` from staging stack |
| Plan wants to recreate OIDC provider | Provider already exists from manual setup | Import or align with existing provider before apply |

## Production (deferred)

Do not run production OIDC apply while staging is the active focus.

When production CI/CD is intentionally approved:

### 1. Plan (required first)

```bash
cd /Users/sandjaieravi/infra/unitsync-aws-infra/envs/production/github-oidc
AWS_PROFILE=unitsync-production-admin terragrunt init
AWS_PROFILE=unitsync-production-admin terragrunt plan
```

Stop and review. Confirm account `982503294631` and role name `us-prod-ap-south-1-iam-role-github-actions-cicd-reg-01`.

### 2. Apply (explicit approval required)

```bash
AWS_PROFILE=unitsync-production-admin terragrunt apply
```

### 3. Configure GitHub `production` environment

1. Create environment **`production`**.
2. Set `AWS_ROLE_ARN` from:

```bash
AWS_PROFILE=unitsync-production-admin terragrunt output -raw role_arn
```

3. Enable **Required reviewers** and add at least one approver.
4. Use `environment: production` in production deploy jobs.

Production trust `sub` claim:

```text
repo:sandjaie/unitsync-aws-infra:environment:production
```

## Security notes

- **No stored AWS keys in GitHub** for OIDC-based deploy jobs.
- **Environment scoping** is the primary guardrail: staging jobs cannot assume production roles.
- **Default role permissions are broad** (`AdministratorAccess`) for bootstrap velocity. Tighten `managed_policy_arns` to least-privilege policies once deploy paths are stable.
- **Production has two gates:**
  1. GitHub Environment required reviewers (runtime deploy approval)
  2. Repo policy: production infrastructure apply is manual and explicit (`AGENTS.md`)

## Related documentation

- [aws-account-setup-tracker.html](aws-account-setup-tracker.html) — section 16 checklist with exact commands
- [aws-account-foundation.md](../design/aws-account-foundation.md) — account IDs and profile conventions
- [aws-architecture-implementation-guide.md](aws-architecture-implementation-guide.md) — full stack apply order
- [naming-conventions.md](../design/naming-conventions.md) — IAM role naming pattern

## References

- [GitHub Actions OIDC in AWS](https://docs.github.com/en/actions/how-tos/secure-your-work/security-harden-deployments/oidc-in-aws)
- [GitHub OIDC token permissions](https://docs.github.com/en/actions/reference/openid-connect-reference)
- [configure-aws-credentials action](https://github.com/aws-actions/configure-aws-credentials)
