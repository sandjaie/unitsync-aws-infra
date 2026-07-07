# UnitSync AWS Staging — Resolved Decisions (Core Handoff)

**Status:** Locked for module implementation
**Date:** 2026-06-25
**Scope:** Decisions handed off from the UnitSync core application, mapped onto
the infra implementation order. Source of truth for runtime variable names is
§14 of the core application doc; this file records how infra encodes them.

These decisions are baked into the modules under `modules/` and `wrappers/`.
Where a decision needs a matching change in the core application, it is called
out under **Core action**.

## 1. Cache engine — Valkey (closed)

- `modules/redis` provisions ElastiCache **Valkey** (latest), proven against
  `ioredis` on DO production. The "Valkey vs Redis 7.x" question is closed.
- Resource names keep the `elasticache-valkey-core` segment.

## 2. DNS provisioning stays in the shared account

- The backend never touches Route 53. `DNS_PROVISIONING_ENABLED=false` is set as
  an SSM config parameter in staging.
- Workload stacks publish DNS targets in the shared account: `ingress` for the
  API alias; `frontend-cac`, `frontend-platform`, and `frontend-docs` for
  CloudFront aliases (same `dns-alias-record` module pattern as `ingress`).
- **Registrar cutover:** `unitsync.one` nameservers were switched at Namecheap
  to Route 53 on 2026-07-01 and finished propagating the same day (confirmed
  `NS_FULLY_SWITCHED` against 8.8.8.8/1.1.1.1/9.9.9.9). All four staging ACM
  certificates (`api` in `ap-south-1`; `platform`, `cac-wildcard`, `docs` in
  `us-east-1`) reached `ISSUED` immediately after. `unitsync.one` also
  carries the live Vercel landing page, Zoho company email, and Resend
  (SES-backed) outbound app email, so those Namecheap records (apex
  `A`/`MX`/`TXT`, `www` `CNAME`, `_dmarc` `TXT`, `zmail._domainkey` `TXT`, and
  the Resend `send.unitsync.one` `MX`/`TXT` + `resend._domainkey` `TXT`) were
  replicated into the Route 53 zone to make the cutover safe. Zoho's SPF stays
  at the apex and Resend's SPF stays on the `send` subdomain, so there is no
  duplicate-SPF-per-host conflict.
- **Pre-AWS staging bridge (completed, decided 2026-07-01):** during the
  nameserver cutover, temporary Route 53 bridge records pointed
  `*.stg.unitsync.one` at the former DigitalOcean droplet and
  `docs.stg.unitsync.one` at Cloudflare Pages so staging stayed reachable while
  NS propagated. The DigitalOcean droplet has been decommissioned; staging
  tenant CAC, platform admin, and API now run on this AWS stack. App aliases
  are published by `ingress`/`frontend-cac`/`frontend-platform`/`frontend-docs`
  in the shared-account Route 53 zone. `docs.stg.unitsync.one` remains
  Cloudflare-managed; the AWS docs frontend in this repo uses
  `docs-site.stg.unitsync.one`. The docs ACM cert was re-issued for
  `docs-site.stg.unitsync.one` on 2026-07-05 after the hostname rename (see
  `envs/staging/certificates/README.md`). Cutover history:
  `envs/staging/certificates/README.md`.

## 3. SQS + EventBridge are inert for staging

- Async/cron is in-process in the app. SQS/EventBridge are **not consumed**.
- `messaging` (SQS) is provisioned for forward-readiness but is inert; nothing in
  the app reads it. EventBridge is deferred.

## 4. Certificates — per-environment wildcards

- ACM/CloudFront wildcards are single-level: `*.unitsync.one` does **not** match
  `greenvalley.stg.unitsync.one`.
- Staging issues `*.stg.unitsync.one` (CloudFront cert in `us-east-1` + ALB cert
  in `ap-south-1`). Production issues `*.app.unitsync.one`.
- Check wildcard-alias/cert conflicts across distributions before apply.

## 5. Secrets (Secrets Manager `/us/<slug>/backend/runtime`)

Always-on runtime secret keys (the minimal staging boot set):

- `WHATSAPP_APP_SECRET`, `WHATSAPP_VERIFY_TOKEN`, `WHATSAPP_ACCESS_TOKEN`
- `WHATSAPP_APP_ID`, `WHATSAPP_BUSINESS_ACCOUNT_ID`, `WHATSAPP_PHONE_NUMBER_ID`
- `PLATFORM_TOTP_ENCRYPTION_KEY` (non-rotating — see below)
- `INTERNAL_OPS_TOKEN` (ops token for token-gated internal endpoints such as
  `GET /internal/version`; unset → endpoint 404s)

`SESSION_SECRET` is intentionally **not** a runtime key (core-confirmed 2026-07-01):
with boot-required `WHATSAPP_APP_SECRET`, the app never reads a separate
`SESSION_SECRET` in deployed envs — omit it from the runtime blob and ECS
task mapping.

`DATABASE_URL` is intentionally **not** a key in this blob (decision G1, §6). IaC
composes it from postgres stack outputs into a dedicated secret
(`/us/<slug>/backend/database-url`) and the ECS task reads it the same way as
`REDIS_PASSWORD` from the cache stack.

Non-rotating keys (rotating breaks decryption of existing data):

- `PLATFORM_TOTP_ENCRYPTION_KEY`

Conditional keys — created only when the feature is enabled in staging. Gated
behind module feature flags (`enable_*`), all **default `false`** for staging now:

- SMS fallback: `MSG91_AUTH_KEY` — `enable_sms = false` (SMS is off in staging).
- Sentry: `SENTRY_BACKEND_DSN` — `enable_sentry = false`. Recommended once the
  backend is wired to Sentry; otherwise backend errors are not reported.
- WhatsApp registration: `WHATSAPP_REGISTRATION_PIN` —
  `enable_whatsapp_registration = false`. Only needed while registering the number.
- Voice IVR: `VOICE_IVR_AUTH_TOKEN`, `VOICE_IVR_WEBHOOK_SECRET`,
  `VOICE_IVR_FINGERPRINT_SECRET` — `enable_voice_ivr = false`.
- Expo: `EXPO_ACCESS_TOKEN` — `enable_expo = false`. **Likely first to flip on:**
  `unitsync-guard-android` runs in staging mode and may need Expo push.
- Email provider API key — `enable_email_provider_key = false`. **Core action:**
  confirm the exact env var name before this flips on (do not guess).

`PG_PASSWORD` is intentionally **not** a runtime key: the RDS password source of
truth is the postgres-stack managed master user secret, and the app reads only
`DATABASE_URL` (decision G1, §6).

`REDIS_PASSWORD` is intentionally **not** a key in this secret either.
ElastiCache AUTH is **always enabled** in staging (`modules/redis` sets
`auth_token` unconditionally — there is no opt-out flag). The value is injected
straight into the ECS container from the **cache stack's own** auth-token
secret (`redis_auth_token_secret_arn`, `modules/ecs-service`), not from this
runtime blob.

**Core confirmation (resolved):** the app reads secrets via `process.env` only (no
Secrets Manager SDK at boot). The ECS task definition maps every always-on runtime
secret key into the container environment:

- From `/us/<slug>/backend/runtime` JSON: `WHATSAPP_APP_SECRET`,
  `WHATSAPP_VERIFY_TOKEN`, `WHATSAPP_ACCESS_TOKEN`, `WHATSAPP_APP_ID`,
  `WHATSAPP_BUSINESS_ACCOUNT_ID`, `WHATSAPP_PHONE_NUMBER_ID`,
  `PLATFORM_TOTP_ENCRYPTION_KEY`, `INTERNAL_OPS_TOKEN` (`WHATSAPP_APP_SECRET` and
  `WHATSAPP_VERIFY_TOKEN` are hard-required at boot).
- From `/us/<slug>/backend/database-url`: `DATABASE_URL` (IaC-composed from
  postgres stack outputs — see §6).
- From `/us/<slug>/cache/valkey/auth-token`: `REDIS_PASSWORD` (see below).

Conditional runtime keys (SMS, Sentry, etc.) are provisioned in the secret blob
when feature flags flip on; wire matching ECS `secrets` entries before enabling
each feature in staging.

No Razorpay variables exist yet — intentionally omitted.

IaC owns secret **names, descriptions, tags, and read permissions only**. Secret
**values** are set out-of-band (manual or controlled deploy), never committed.

## 6. DATABASE_URL composition (decision G1)

The app reads **only** `DATABASE_URL`. There is no discrete
`PGHOST`/`PGPASSWORD`/`PGDATABASE` runtime path. The previous discrete `PG*`
SSM/secret keys are removed from the runtime contract.

### Mechanism (IaC-composed, no manual step)

**`modules/secrets` composes `DATABASE_URL` automatically** from the postgres
stack outputs wired into `app-config`:

```
postgres://app:<RDS_PASSWORD>@<rds-host>:5432/unitsync?uselibpqcompat=true&sslmode=require
```

- Password is read from the RDS managed master user secret
  (`database_password_secret_arn` output).
- Host/port/db/user come from postgres outputs and module defaults (`unitsync`,
  `app`, `5432`).
- **`uselibpqcompat=true` is required:** current `pg` / `pg-connection-string`
  treats bare `sslmode=require` as `verify-full`, which fails against RDS when
  `PG_CA_CERT_PATH` is empty (staging). The compat flag restores libpq semantics
  (encrypt without verifying the server cert) — acceptable for staging per §6
  below; mount the RDS CA bundle and drop the flag before production.
- The composed URL is stored in a **dedicated** Secrets Manager secret
  `/us/<slug>/backend/database-url` (not the runtime JSON blob).
- The ECS task definition injects `DATABASE_URL` from that secret ARN — the
  same pattern as `REDIS_PASSWORD` from the cache auth-token secret.
- Re-applying `app-config` after an RDS password rotation updates the URL.

Why not in the runtime JSON blob: mixing IaC-managed values with operator-owned
keys in one JSON object requires fragile `ignore_changes` handling. A dedicated
secret keeps postgres-derived credentials fully automated.

Why not discrete `PG_*` env vars: contradicts the app contract (app reads only
`DATABASE_URL`). Rejected.

### Core confirmation (resolved)

- **Confirmed:** the app uses `pg` (node-postgres) and reads only `DATABASE_URL`
  (no `PGHOST`/discrete `PG_*`). No `PG_PASSWORD` needed — matches the
  implementation above.
- **Confirmed:** db `unitsync`, user `app` is correct; the app accepts whatever
  the URL contains and hardcodes nothing.
- **New finding (core):** bare `?sslmode=require` in the URL is **not** safe
  with current `pg` — the driver treats it as `verify-full` unless
  `uselibpqcompat=true` is also present. With `PG_CA_CERT_PATH` empty (staging),
  that yields `SELF_SIGNED_CERT_IN_CHAIN` at boot. IaC therefore composes
  `?uselibpqcompat=true&sslmode=require`. Verified TLS needs `PG_CA_CERT_PATH`
  pointing at the RDS global CA bundle mounted in the task — same pattern as
  `REDIS_CA_CERT_PATH`. **Acceptable for staging as unverified TLS; must mount
  the real CA bundle, set `PG_CA_CERT_PATH`, and drop `uselibpqcompat` before
  production.**

**Production follow-up:** mount the RDS global CA bundle in the backend task
(same delivery mechanism as `REDIS_CA_CERT_PATH` — typically baked into the
container image) and set `PG_CA_CERT_PATH` / `REDIS_CA_CERT_PATH` in SSM to the
in-container path before the production apply.

## 7. Backend config boundary — Secrets Manager vs SSM vs generated container env

Backend runtime configuration comes from **three** independent sources, and a
value must live in exactly one of them. This section is the single source of
truth for which one; it was rewritten on 2026-07-01 after finding that
duplicate/dead entries had crept into SSM (see "Guard-rail" below).

**The rule (apply in order):**

1. **Sensitive/rotatable → Secrets Manager runtime blob** (`modules/secrets`
   `base_runtime_secret_keys`, §5). IaC owns only key names; values are always
   set out-of-band.
2. **Fully knowable from Terraform alone → the ECS task's generated container
   `environment`** (`modules/ecs-service` `generated_environment`). This
   covers both values wired in via `dependency` blocks on another stack's
   output (`REDIS_HOST`, bucket names) *and* plain `env.hcl` locals computed
   directly in `backend-service`'s own `terragrunt.hcl` (`BASE_DOMAIN`,
   `API_PUBLIC_BASE_URL`, `PLATFORM_ADMIN_ORIGIN`) — either way, Terraform
   already knows the value with no operator input needed. **Never** duplicate
   these into SSM — the ECS agent doesn't read them from there (see
   guard-rail).
3. **Non-secret, not derivable, and the app always needs a value present →
   SSM parameter** (`modules/secrets` `config_parameter_keys`). Seeded with a
   real value when known, otherwise the `managed-out-of-band` placeholder
   until an operator sets the real value.
4. **Non-secret, not derivable, and the app has a safe "if absent, do X"
   fallback that staging wants right now → omit from Terraform entirely.**
   AWS SSM rejects empty-string parameter values, so the only alternative to
   omitting the key is the `managed-out-of-band` placeholder — a non-empty
   string that defeats `??`/`||`-style fallbacks in app code (a real bug we
   found and fixed for `PREAPPROVAL_PASS_PUBLIC_BASE_URL`, `CAC_DEEP_LINK_BASE`
   and `COMMUNITY_ADMIN_ORIGIN` below).

**Guard-rail:** `modules/ecs-service` has a `check` block that fails
`plan`/`apply` if any `config_parameter_names` key also appears in
`generated_environment`, so rule 2's "never duplicate into SSM" is enforced by
OpenTofu itself, not just by convention.

### Tier 2 — generated container environment (no SSM, no Secrets Manager)

Set directly by `modules/ecs-service` from its own dependency inputs. Note
that "derivable from Terraform" includes plain `env.hcl` locals computed
independently in each stack's own `terragrunt.hcl` (like `BASE_DOMAIN`), not
just values that flow through another stack's `dependency` block — that
broader reading is what moved `API_PUBLIC_BASE_URL`/`PLATFORM_ADMIN_ORIGIN`
here on 2026-07-01 (they were previously, inconsistently, routed through SSM
even though they're computed the exact same way as `BASE_DOMAIN`):

- `NODE_ENV=production`, `UNITSYNC_ENV`, `AWS_REGION`, `BASE_DOMAIN`,
  `API_PUBLIC_BASE_URL`, `PLATFORM_ADMIN_ORIGIN`, `MULTI_SOCIETY_HOSTING=true`,
  `DNS_PROVISIONING_ENABLED=false` — all computed from `env.hcl` locals
  directly in `backend-service`'s own `terragrunt.hcl`.
- `PG_CA_CERT_PATH` (empty in staging — see §6 core confirmation).
- `REDIS_HOST`, `REDIS_PORT`, `REDIS_TLS`, `REDIS_CA_CERT_PATH` (empty in
  staging, same reasoning as `PG_CA_CERT_PATH`) — from the `cache` stack.
- `MEDIA_BUCKET`, `BULK_UPLOAD_UPLOADS_BUCKET`, `BULK_UPLOAD_REPORTS_BUCKET` —
  from the `storage` stack.

### Tier 3 — SSM config parameters (`/us/<slug>/backend/config/<NAME>`)

WhatsApp per-env identifier (genuinely external, Meta-assigned — cannot be
derived): `WHATSAPP_PUBLIC_PHONE_E164`. Placeholder until operator-set.
`WHATSAPP_PHONE_NUMBER_ID`, `WHATSAPP_BUSINESS_ACCOUNT_ID`, and `WHATSAPP_APP_ID`
are stored in the runtime secret JSON (Tier 1) instead. As of 2026-07-07
`WHATSAPP_PUBLIC_PHONE_E164` is the **only** SSM config parameter — every other
non-secret value is either Tier 2 (derivable) or Tier 4 (omitted).

### Tier 4 — intentionally omitted from Terraform entirely

- `CAC_BASE_URL` — **dead code**: core's own config audit
  (`docs/reference/configuration/config-audit-2026-05-31.md` in the core repo)
  confirms it has no reader; the code uses `CAC_DEEP_LINK_BASE` instead. Not
  created in SSM at all.
- `COMMUNITY_ADMIN_ORIGIN` — **core-confirmed** (resolved): the localhost
  fallback is never used once `BASE_DOMAIN` is set — tenant CAC subdomains
  (`*.stg.unitsync.one`) are auto-covered by the app's `BASE_DOMAIN`-derived
  CORS regex. The intended steady-state is *absent*, not placeholder-until-set
  and not an explicit empty string (AWS SSM rejects empty-string parameter
  values outright), so it is not created in SSM.
- `CAC_DEEP_LINK_BASE` — used by WhatsApp complaint-link templates, but the
  app's own fallback (`https://cac.unitsync.one/{{1}}`) is the **production**
  apex domain, so it isn't a safe default for staging either. Not needed for
  the current staging scope (decided 2026-07-01); left out of Terraform for
  now rather than set to a value that would defeat the fallback. Add back
  once the feature is exercised in staging and the correct tenant-aware value
  is confirmed.
- `PREAPPROVAL_PASS_PUBLIC_BASE_URL` — **core-confirmed** (resolved): falls
  back to `API_PUBLIC_BASE_URL` in app code
  (`PREAPPROVAL_PASS_PUBLIC_BASE_URL ?? BACKEND_PUBLIC_BASE_URL ??
  API_PUBLIC_BASE_URL`), safe to leave absent. Do not set a placeholder or a
  mirrored value — core's explicit instruction is to omit it entirely rather
  than have infra duplicate `API_PUBLIC_BASE_URL` into a second parameter.

Intentionally **not** created anywhere (leave unset — app defaults are
correct, **core-confirmed**): `LOG_LEVEL`, `PORT`,
`WHATSAPP_TOKEN_CHECK_TIMEOUT_MS`, `EMAIL_*`, `SMS_*`, `MSG91_DLT_TEMPLATE_ID`,
`MSG91_SENDER_ID`, `BULK_UPLOAD_WORKER_INTERVAL_MS`,
`BULK_UPLOAD_STALE_JOB_MINUTES`, `SENTRY_ENVIRONMENT`,
`SENTRY_TRACES_SAMPLE_RATE`, `PLATFORM_LEAD_OPERATOR_IDS`.

Intentionally **not** created (must-not-be-set / unread by code,
**core-confirmed**):

- `ENABLE_API_DOCS`, `ENABLE_DEV_ROUTES`, `DEV_ROUTES_ALLOWED_IPS` — core §14.8
  says these must not be enabled in staging; absent = off, the safe state.
- `MEDIA_STORAGE_MODE` — no code reads it (phantom param), **core-confirmed**.
- `*_STORAGE_MODE` (incl. `BULK_UPLOAD_STORAGE_MODE`) — **decision G3
  updated**: the app now defaults to S3.
- `S3_ENDPOINT` — AWS SDK derives the regional S3 endpoint; a custom
  `S3_ENDPOINT` would break SigV4/presigning against real S3.

## 8. Storage — SSE-S3 for staging (decision G4)

- `modules/storage` encrypts all three buckets with **SSE-S3 (AES256)**.
- Rationale: SSE-S3 needs no `kms:GenerateDataKey`/`kms:Decrypt` grant on the
  task role, so presigned PUT/GET do not 403. If ever switched to SSE-KMS, grant
  those KMS actions on the bucket key to the ECS task role.
- Buckets are private (public access fully blocked), versioned, with lifecycle
  rules for aborted multipart uploads and old versions.

## 9. Backend service (`ecs-service`)

- **Always-on**: `desired_count >= 1`, no scale-to-zero. The in-process
  cron/workers (expiries, SLAs, nudges) die at zero.
- Health check: `GET /healthz` on container port **3000**.
- Container secrets (`process.env`, no SDK): `DATABASE_URL` (database-url
  secret), `WHATSAPP_APP_SECRET`, `WHATSAPP_VERIFY_TOKEN`,
  `WHATSAPP_ACCESS_TOKEN`, `WHATSAPP_APP_ID`, `WHATSAPP_BUSINESS_ACCOUNT_ID`,
  `WHATSAPP_PHONE_NUMBER_ID`, `PLATFORM_TOTP_ENCRYPTION_KEY`, `INTERNAL_OPS_TOKEN`
  (runtime JSON keys), `REDIS_PASSWORD` (cache auth-token secret), and
  `WHATSAPP_PUBLIC_PHONE_E164` (SSM config). No `SESSION_SECRET` — see §5.
- Task role (least privilege, no static AWS keys):
  - S3 read/write on the three staging buckets.
  - `secretsmanager:GetSecretValue` on `/us/<slug>/backend/runtime/*`.
  - `secretsmanager:GetSecretValue` on the RDS managed password secret and the
    cache-owned Valkey auth-token secret.
  - `ssm:GetParametersByPath` on `/us/<slug>/backend/config/*`.
  - SQS send on the outbound queue (inert today, granted for readiness).
  - CloudWatch Logs write.
  - (+ KMS only if storage is switched to SSE-KMS — not today.)

## 10. Flyway migration step (decision G5)

- A one-shot ECS task (`*-ecs-task-flyway-migrate-*`) runs a dedicated migrator
  image (Flyway CLI + this release's SQL migration files, built and pushed to
  the shared `migrate` ECR repository, tagged via `flyway_image_tag`) against
  RDS **before** the backend service takes traffic.
- The Flyway task definition and the backend service are both declared in
  `modules/ecs-service`, so the gate is enforced in-apply: a `null_resource`
  runs the migration task (`aws ecs run-task` + wait) and `aws_ecs_service.backend`
  `depends_on` it. This re-runs only when the Flyway task definition changes
  (i.e. `flyway_image_tag` is bumped for a schema-changing release), and fails
  the `tofu apply` if `migrate` does not exit 0 — the service is never
  created/updated against an unmigrated database.
- Requires the `aws` CLI and ECS `RunTask`/`DescribeTasks`/`PassRole`
  permissions in the apply-time credentials (the same profile already used for
  `terragrunt apply`).

## 11. Frontends — per-environment build args (not promotable bundles)

- The `dist/` for each SPA is environment-specific and **cannot** be promoted
  staging→prod unchanged.
- CAC build args: `VITE_BASE_DOMAIN=stg.unitsync.one`,
  `VITE_API_URL=https://api.stg.unitsync.one`, `VITE_GIT_SHA`.
- Platform Admin build args: its own `VITE_API_URL` + `VITE_GIT_SHA`.
- Guard Android app calls the backend API directly — no CloudFront/S3 frontend.

## Note on path slug

The handoff wrote `/us/staging/backend/...`. Infra normalizes to the
**slug** form `/us/stg/backend/...` per `naming-conventions.md` (the existing
contract). Production is `/us/prod/backend/...`.
