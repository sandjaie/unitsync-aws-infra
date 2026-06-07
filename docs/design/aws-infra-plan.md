# UnitSync AWS Infrastructure-as-Code — Design Plan

**Repo:** `unitsync-aws-infra` (`https://github.com/sandjaie/unitsync-aws-infra.git`)
**Status:** Design locked (brainstorm complete) — ready for implementation planning
**Date:** 2026-06-07
**Owner:** sandjaie (solo dev)
**Supersedes/extends:** `UnitSync/docs/infra/aws/aws-architecture.md` (the *what-runs-where*); this doc adds the *how-it-is-built-from-code* (IaC) layer.

---

## 0. What this document is

The `aws-architecture.md` doc in the main UnitSync repo already decided **what runs where** on AWS (region, ECS Fargate backend, RDS Postgres, ElastiCache Redis, ALB, S3+CloudFront SPAs, SQS, SSM, ECR, Route 53, CloudWatch, Phase A vs Phase B sizing, ≤$200/mo budget).

This document is the **infrastructure-as-code layer** that *builds* that architecture: the tooling, repo structure, module decomposition, state strategy, bootstrap, CI/CD, observability cloud-primitives, and the first-apply sequencing.

**This is a planning artifact.** It is executed against the `unitsync-aws-infra` repo via a subsequent implementation plan.

---

## 1. Locked decisions

| Concern | Decision |
|---|---|
| IaC engine | **OpenTofu** (`tofu`) — BSL-free, drop-in Terraform-compatible |
| Orchestration | **Terragrunt** for env roots (DRY backend/provider/locals); plain modules underneath |
| State backend | **S3 bucket** `unitsync-tf-state`, **S3-native locking** (`use_lockfile = true`) — **no DynamoDB** |
| State bootstrap | committed `bootstrap/` stack: runs once with local state, then `tofu init -migrate-state` into the bucket it created |
| Module structure | **reusable modules** + **thin Terragrunt env roots** |
| Module versioning | **single repo-wide git tag** `infra-vX.Y.Z`; env roots pin `?ref=` via a per-stack `module_ref` local that *defaults* to the global tag (structured so per-module versioning is a later config change, not a rewrite) |
| Dev↔prod source switch | hybrid: `INFRA_LOCAL_MODULES=true` → on-disk module path (fast iteration, no tagging); default → pinned git ref |
| Environments | **AWS `prod` only** now. `envs/staging/` scaffolded but EMPTY — DigitalOcean remains the staging/demo env (~$30/mo Docker Compose droplet, untouched) |
| Region | `ap-south-1` (Mumbai) — locked by Indian data residency |
| Apply model | **local apply** (admin creds, from laptop) + **CI plan/validate/lint/security-scan** on PRs via OIDC read role. CI never applies. |
| Frontends | **2** S3+CloudFront distributions: CAC + Platform Admin. Guard surface is native Android → ALB directly, no CloudFront |
| Cost posture | Phase A sizing, single env, ~$120–140/mo |

### 1.1 Scope exclusions (explicit non-goals)

- **App-level observability stays in the main UnitSync repo as Epic 45** — Sentry SDK installs, Pino config, the 3 new alert-runner rules, the Platform Admin "Unreachable Residents" view. This infra repo provisions only the **cloud-side primitives** (CloudWatch/SNS/Lambda/SSM-slots/EventBridge).
- **ERP entirely excluded.** UnitSyncERP is a separate entity with its own scope and planning, not in the current application. **No** Aurora MariaDB, **no** Frappe EC2 host, **no** `erp_<slug>` schemas, **no** `{slug}-erp.unitsync.one` DNS, **no** ERP SSM paths, **no** `modules/erp-runtime`. When ERP is eventually built it gets its own infra treatment (likely its own module set or repo). The `erp-sync-*` observability rules stay dormant (`UNITSYNCERP_ENABLED=false`).
- **Marketing apex** `unitsync.one` / `www.unitsync.one` stays on **Vercel** — Route 53 in this repo must NOT create/stomp the apex A record.

---

## 2. Repo layout

```
unitsync-aws-infra/
├── README.md                      # what this is, how to apply, version/tag flow
├── .github/workflows/
│   └── ci.yml                     # PR: tofu fmt -check, validate, tflint, tfsec/trivy, plan → PR comment
├── .tflint.hcl                    # lint ruleset (AWS plugin)
├── root.hcl                       # Terragrunt root: remote_state, provider gen, common locals/tags, module-source switch
│
├── bootstrap/                     # runs ONCE, local state → migrates into S3
│   ├── main.tf                    # state bucket (versioned, SSE, public-block, use_lockfile)
│   ├── oidc.tf                    # GitHub OIDC provider + CI plan role (read-scoped)
│   ├── variables.tf  outputs.tf
│   └── README.md                  # the one-time bring-up procedure
│
├── modules/                       # reusable, versioned as a unit via infra-vX.Y.Z
│   ├── network/                   # VPC, public+private subnets (1 AZ now / 2-AZ ready), IGW, route tables, 4 SGs
│   ├── alb/                       # ALB, 443 listener (ACM ap-south-1), 80→443 redirect, IP target group, access logs→S3
│   ├── ecs-service/               # cluster, backend task def, service, task+exec IAM roles, /healthz, autoscaling stub
│   ├── ecr/                       # unitsync/backend repo + lifecycle (keep 10 tagged, expire untagged 7d)
│   ├── rds/                       # Postgres 18, single-AZ, db.t4g.micro, gp3, force_ssl, 7d snapshots, SG, prevent_destroy
│   ├── redis/                     # ElastiCache Redis 7, single node cache.t4g.micro, encryption at-rest+transit, SG
│   ├── cdn-spa/                   # REUSABLE: S3 (private+OAC) + CloudFront + SPA-fallback fn + us-east-1 cert wiring
│   ├── dns/                       # Route 53 zone lookup, static records, per-society record helper, email DNS (SPF/DKIM/DMARC)
│   ├── secrets/                   # SSM SecureString param tree /unitsync/<env>/* — NAMES ONLY, values manual
│   ├── sqs/                       # whatsapp-outbound-queue + DLQ (maxReceive 5), 60s visibility
│   └── observability/             # log groups, 6 alarms, SNS, SNS→Discord Lambda, cw→Loki Lambda, EventBridge alerts:run
│       └── lambda/{discord-adapter,loki-forwarder}/   # vendored Lambda source (infra glue, not app logic)
│
└── envs/
    ├── prod/                       # thin Terragrunt roots; pin ?ref via module_ref local
    │   ├── env.hcl                 # prod inputs: instance sizes, domain, cidr, retention, module_ref default
    │   ├── network/terragrunt.hcl
    │   ├── data/terragrunt.hcl     # rds + redis            (depends_on network)
    │   ├── compute/terragrunt.hcl  # alb+ecs-service+ecr+sqs+secrets (depends_on data)  ← renamed from "platform" to avoid Platform-Portal clash
    │   ├── frontends/terragrunt.hcl# cdn-spa ×2 + dns       (depends_on compute)
    │   └── observability/terragrunt.hcl                     # (depends_on compute)
    └── staging/                    # scaffolded, EMPTY for now (DO is staging). Same shape when populated.
```

### 2.1 Why these choices

- **`compute/` not `platform/`** — "platform" collides with the Platform Portal app surface. `compute/` unambiguously = the running application/API tier.
- **Dependency-ordered stacks** (`network → data → compute → frontends → observability`) wired by Terragrunt `dependency` blocks → small fast plans, controlled blast radius, clear apply order. Not one mega-root.
- **Granular modules, consolidated `compute` stack** — one-job folders at the **module** level (`modules/ecr`, `modules/sqs`, …) but ONE `compute/` root that wires the 5 modules ECS binds together (ALB/ECR/SQS/SSM). Avoids 5-way cross-stack dependency plumbing for resources that change & apply together. Lowest friction on the most common change.
- **`cdn-spa` is one reusable module instantiated ×2** (CAC + platform-admin).

---

## 3. Bootstrap, state & module-versioning flow

### 3.1 Bootstrap (one-time, solves chicken-and-egg)

```bash
cd bootstrap/
tofu init                 # local state, no backend yet
tofu apply                # creates: state bucket, GitHub OIDC provider, CI plan role
# add the S3 backend block, then:
tofu init -migrate-state  # bootstrap state moves local → S3
git add bootstrap/ && git commit
```

Bootstrap creates:
- `unitsync-tf-state` S3 bucket — versioning on, SSE-S3, full public-access-block, `use_lockfile = true` (S3-native locking, no DynamoDB).
- GitHub OIDC identity provider.
- **CI plan role** — read-scoped, assumable only by `repo:sandjaie/unitsync-aws-infra` via OIDC. **No apply role** (applies are local with admin identity).

### 3.2 State key layout (one state file per stack, single bucket)

```
s3://unitsync-tf-state/prod/network/terraform.tfstate
s3://unitsync-tf-state/prod/data/terraform.tfstate
s3://unitsync-tf-state/prod/compute/terraform.tfstate
s3://unitsync-tf-state/prod/frontends/terraform.tfstate
s3://unitsync-tf-state/prod/observability/terraform.tfstate
```

`root.hcl` derives the key from `path_relative_to_include()` — never hand-written.

### 3.3 Module source switch (in `root.hcl`)

```hcl
locals {
  module_ref    = get_env("INFRA_MODULE_REF", local.env_module_ref)   # default = global tag from env.hcl
  use_local     = get_env("INFRA_LOCAL_MODULES", "false") == "true"
  module_source = local.use_local
    ? "${get_repo_root()}/modules"
    : "git::https://github.com/sandjaie/unitsync-aws-infra.git//modules"
}
```

Each stack:
```hcl
terraform {
  source = local.use_local
    ? "${local.module_source}/network"
    : "${local.module_source}/network?ref=${local.module_ref}"
}
```

### 3.4 Versioning flow

- **Dev loop:** `export INFRA_LOCAL_MODULES=true` → edit `modules/x` → `terragrunt plan` on-disk, no tagging, instant.
- **Promotion to prod:**
  1. Merge module change to `main`.
  2. `git tag infra-v0.5.0 && git push --tags`.
  3. Bump `module_ref` default in `envs/prod/env.hcl` (committed) via PR.
  4. CI plans → review diff → merge → `terragrunt apply` locally.
- **Single repo-wide tag** → one number to reason about; modules co-evolve, so the tag tells the truth. Per-module versioning becomes worthwhile only when AWS staging exists (independent soak lifelines) — and the `module_ref`-as-local structure makes that switch a config change, not a rewrite.

---

## 4. Module catalog

| Module | Provisions | Per-env inputs | Phase-B knobs (off now) |
|---|---|---|---|
| `network` | VPC `10.0.0.0/16`, public+private subnets AZ-a, IGW, route tables, 4 SGs | `cidr`, `az_count=1` | `az_count=2`, NAT GW |
| `alb` | ALB, 443 listener (ACM ap-south-1), 80→443 redirect, IP target group, access logs→S3 (30d) | `certificate_arn`, `domain` | WAF |
| `ecs-service` | `unitsync-prod` cluster, backend task def (0.25vCPU/512MB, arm64), service (desired=1), task+exec IAM roles, `/healthz` | `image_tag`, `cpu`, `memory`, `desired_count` | autoscaling, dedicated worker |
| `ecr` | `unitsync/backend` repo, lifecycle (keep 10, expire untagged 7d) | — | — |
| `rds` | Postgres 18, single-AZ, db.t4g.micro, 20GB gp3, `force_ssl=1`, 7d snapshots, private subnet, `prevent_destroy` | `instance_class`, `allocated_storage`, `multi_az=false` | `multi_az=true`, RDS Proxy |
| `redis` | ElastiCache Redis 7, single node cache.t4g.micro, encryption at-rest+transit | `node_type`, `num_nodes=1` | replication group |
| `cdn-spa` | reusable: S3 (private+OAC) + CloudFront + SPA-fallback fn + us-east-1 cert | `bucket_name`, `aliases`, `cert_arn_us_east_1` | — |
| `dns` | Route 53 zone lookup, static records (`api`, `platform`), per-society helper, email DNS (SPF/DKIM/DMARC). NEVER touches apex | `zone_id`, `alb_dns`, `cf_domains` | Meta IP allowlist |
| `secrets` | SSM SecureString tree `/unitsync/prod/*` — app + observability slots. NAMES ONLY | `parameter_names` (map) | Secrets Manager + rotation |
| `sqs` | `whatsapp-outbound-queue` + DLQ (maxReceive 5), 60s visibility | — | dedicated worker |
| `observability` | see §6 | `discord_webhook_ssm_arn`, `alarm_thresholds` | Container Insights, Tempo |

### 4.1 Secrets — value handling (locked)

IaC owns **existence, name, type, structure** of each SSM parameter — **never the value**.

```hcl
resource "aws_ssm_parameter" "this" {
  for_each    = var.parameter_names          # names + descriptions, NO values
  name        = "/unitsync/${var.env}/${each.value.path}"
  type        = "SecureString"
  description = each.value.description
  value       = "PLACEHOLDER_SET_MANUALLY"   # written once at create; never reconciled
  lifecycle { ignore_changes = [value] }     # tofu never reverts your manual value → no drift
}
```

- Create the parameter → you set the real value manually (console/CLI) → `ignore_changes = [value]` means tofu never touches it again.
- Renaming `name` in code → normal create-new + destroy-old. Structure is code-managed; value is hand-managed.
- The real secret never re-enters Terraform state (only the throwaway placeholder does, at create time, encrypted). Cleanest posture available with SSM + Terraform.
- Module input is a **map of parameter definitions** (path + description). The IaC is the *registry of what secrets exist*; you keep the values.

---

## 5. CI/CD, apply workflow & safety rails

### 5.1 CI (`.github/workflows/ci.yml`) — every PR, never applies

1. `tofu fmt -check`
2. `tofu validate` (per stack)
3. `tflint` (AWS ruleset)
4. `tfsec` **or** `trivy config` (open SGs, unencrypted resources, public buckets)
5. `terragrunt run-all plan` via OIDC **CI plan role** → plan posted as PR comment

CI gets only the read-scoped OIDC plan role. It cannot mutate infra.

### 5.2 Apply — local, your hands

```bash
export INFRA_LOCAL_MODULES=false        # pinned tag
cd envs/prod/<stack>
terragrunt plan                         # review
terragrunt apply                        # admin creds (SSO / named profile)
```
First bring-up order: `network → data → compute → frontends → observability`.

### 5.3 Safety rails

- **`prevent_destroy = true`** on: RDS instance, state bucket, ECR repo, media/upload S3 buckets.
- Pinned `required_version` (tofu), pinned AWS provider version, pinned module ref.
- `root.hcl` injects default tags on every resource: `Project=unitsync`, `Env=prod`, `ManagedBy=opentofu`, `Repo=unitsync-aws-infra`.
- `.gitignore`: `.terragrunt-cache/`, `*.tfstate*`, `.terraform/`, real-value `*.tfvars`.

---

## 6. Observability infrastructure (cloud-side only)

The **infra-repo half** of the locked observability design (`UnitSync/docs/design/observability/`). The app-side half is Epic 45 in the main repo. `modules/observability` provisions every cloud prerequisite Epic 45 §5 lists.

| Resource | Detail |
|---|---|
| CloudWatch log group | `/ecs/unitsync/prod/backend`, 14-day retention (wired from `ecs-service` awslogs driver) |
| 6 CloudWatch alarms | ALB 5xx > 1%/5min · RDS CPU > 80%/10min · RDS free storage < 2GB · Fargate running-task = 0 · ALB unhealthy targets · RDS connections > 80% |
| SNS topic | `unitsync-prod-alerts` — alarms publish here |
| SNS→Discord Lambda | `discord-adapter` — SNS → format → Discord webhook (URL from SSM at runtime). Source vendored in `modules/observability/lambda/discord-adapter/` |
| Email fallback | SNS email subscription on same topic (fires if Discord webhook down) |
| cw→Loki forwarder Lambda | `loki-forwarder` — CW Logs subscription filter → Grafana Cloud Loki push (creds from SSM). Source vendored alongside |
| EventBridge schedule | `alerts-run` rule, 5-min rate → `ECS RunTask` on backend task with `alerts:run` command override (AWS-native replacement for the DO droplet cron) |
| SSM slots (via `secrets`) | `observability/sentry_dsn_{backend,cac,guard,platform}`, `observability/discord_webhook`, `observability/loki_push_url`, `observability/loki_user`, `observability/uptimerobot_key`, `observability/healthchecks_*` — names only, values manual |

**NOT in infra repo (SaaS console / Epic 45):** Sentry projects, Grafana Cloud workspace + dashboards, UptimeRobot monitors, Healthchecks.io checks. Infra stores only the credentials to reach them (SSM) and the forwarder that feeds them (Lambda). A manual **SaaS bootstrap checklist** belongs in the repo README.

---

## 7. Execution sequencing & first-apply runbook

**Phase 0 — Repo skeleton & bootstrap (once)**
1. Scaffold `root.hcl`, `.tflint.hcl`, `.github/workflows/ci.yml`, `.gitignore`, `README.md`.
2. Apply `bootstrap/` with local state → state bucket, OIDC provider, CI plan role.
3. `tofu init -migrate-state` → bootstrap state into bucket. Commit.
4. Verify CI on a throwaway PR (plan/validate/tflint/tfsec green via OIDC).

**Phase 1 — Network**
5. `modules/network` + `envs/prod/network/` → VPC, subnets, IGW, 4 SGs. Apply.

**Phase 2 — Data**
6. `modules/{rds,redis}` + `envs/prod/data/` (depends_on network). Apply. `prevent_destroy` on RDS.
7. Populate DB/Redis connection SSM values manually from the `data` outputs.

**Phase 3 — Compute**
8. `modules/{ecr,secrets,sqs,alb,ecs-service}` + `envs/prod/compute/` (depends_on data).
9. Apply `ecr` + `secrets` first within the stack. **Populate all secret values manually now.**
10. Push first backend image to ECR (main repo Docker build → tag → push).
11. Apply rest of `compute` → ALB + ECS up. Verify `https://<alb-dns>/healthz` → 200.

**Phase 4 — Frontends & DNS**
12. `modules/cdn-spa` ×2 (CAC + platform-admin) + `modules/dns` + `envs/prod/frontends/`.
13. Issue + validate **us-east-1 ACM cert** for CloudFront (separate from ALB's ap-south-1 cert).
14. Apply → 2 CloudFront distributions + Route 53 records (`api`, `platform`, `*-admin-console` wildcard). **Do not touch the apex** (Vercel).
15. Build + `s3 sync` the CAC + platform-admin `dist/` bundles.

**Phase 5 — Observability**
16. `modules/observability` + `envs/prod/observability/` (depends_on compute) → log groups, 6 alarms, SNS, 2 Lambdas, EventBridge `alerts:run`.
17. Populate observability SSM values. Run the SaaS bootstrap checklist (Sentry, Grafana, UptimeRobot, Healthchecks).
18. Tag `infra-v1.0.0`; pin all env roots to it. First released infra version.

**Phase 6 — Meta cutover (when you choose)**
19. Point Meta webhook URL → `https://api.unitsync.one/webhook` (AWS). DO staging `*.stg.unitsync.one` untouched.

---

## 8. Doc-corrections to carry back to the main UnitSync repo

Per the same-PR doc-sync rule, when this IaC lands, fix in `UnitSync/docs/infra/aws/aws-architecture.md` (+ related):

- Platform Portal DNS: `admin.unitsync.one` → **`platform.unitsync.one`**
- "Terraform" → **"OpenTofu"** throughout
- DynamoDB lock table → **S3-native locking** (no DynamoDB)
- Guard-PWA CloudFront entries → **removed** (2 distributions, not 3)
- Add **"ERP excluded — future separate entity"** non-goal
- State backend: env roots are **Terragrunt**, not flat per-env `.tf`
- Compute stack named **`compute/`**, not `platform/`

---

## 9. Open items for the implementation-planning phase

- Exact AWS provider + tofu version pins.
- `tfsec` vs `trivy config` choice (both viable; trivy is broader).
- Lambda runtime/language for the two vendored functions (Node vs Python).
- Whether `secrets` lives inside `compute/` (current decision) or splits out later if secret churn proves annoying.
- ACM cert request automation vs manual first-issue.
