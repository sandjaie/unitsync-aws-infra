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
- Workload stacks only **output** DNS targets; the shared account publishes the
  `*.stg.unitsync.one` wildcard and ACM validation records.
- **Registrar cutover deferred:** `unitsync.one` still uses Namecheap nameservers
  during initial staging deployment. Route 53 hosted zone and ACM validation
  CNAMEs are prepared in the shared account; flip nameservers at Namecheap to the
  Route 53 delegation set **after** application deployment, then wait for ACM
  `ISSUED` and publish application alias records. Operational steps:
  `envs/staging/certificates/README.md` (section *Registrar cutover deferred*).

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

Always-on runtime secret keys:

- `WHATSAPP_APP_SECRET`, `WHATSAPP_VERIFY_TOKEN`, `WHATSAPP_ACCESS_TOKEN`
- `PLATFORM_TOTP_ENCRYPTION_KEY` (non-rotating — see below)
- `MSG91_AUTH_KEY`
- `SENTRY_BACKEND_DSN`
- `SESSION_SECRET` (added — always present)
- `DATABASE_URL` (see §6)

Non-rotating keys (rotating breaks decryption of existing data):

- `PLATFORM_TOTP_ENCRYPTION_KEY`

Conditional keys — created only when the provider is enabled in staging. Gated
behind module feature flags (`enable_*`), all **default `false`** for staging now:

- Voice IVR: `VOICE_IVR_AUTH_TOKEN`, `VOICE_IVR_WEBHOOK_SECRET`,
  `VOICE_IVR_FINGERPRINT_SECRET` — `enable_voice_ivr = false`.
- Expo: `EXPO_ACCESS_TOKEN` — `enable_expo = false`. **Likely first to flip on:**
  `unitsync-guard-android` runs in staging mode and may need Expo push.
- Email provider API key — `enable_email_provider_key = false`. **Core action:**
  confirm the exact env var name before this flips on (do not guess).

No Razorpay variables exist yet — intentionally omitted.

IaC owns secret **names, descriptions, tags, and read permissions only**. Secret
**values** are set out-of-band (manual or controlled deploy), never committed.

## 6. DATABASE_URL composition (decision G1)

The app reads **only** `DATABASE_URL`. There is no discrete
`PGHOST`/`PGPASSWORD`/`PGDATABASE` runtime path. The previous discrete `PG*`
SSM/secret keys are removed from the runtime contract.

### Recommended mechanism (infra recommendation to core)

**Ship `DATABASE_URL` as a first-class key in the runtime Secrets Manager
secret**, composed once by the controlled deploy/provisioning step:

```
postgres://app:<RDS_PASSWORD>@<rds-host>:5432/<db>?sslmode=require
```

- IaC creates the `DATABASE_URL` key name in the runtime secret; the **value** is
  written by the deploy step, which reads the RDS endpoint and the RDS managed
  master user secret from the `postgres` stack outputs.
- RDS forces TLS, so `sslmode=require` is mandatory in the URL.
- The ECS task definition maps the `DATABASE_URL` secret key straight into the
  container environment. **No discrete `PG_*` env vars, no entrypoint assembly,
  no app image change.**

Why this over the alternatives:

- *Compose in the task entrypoint* (ship password + host/db in SSM, build
  the URL at container boot): works, but adds entrypoint shell logic and a custom
  image concern, and spreads the contract across SSM + Secrets Manager. Rejected
  as the default.
- *Keep discrete `PG_*` vars too*: contradicts the app contract (app reads only
  `DATABASE_URL`) and doubles the surface. Rejected.

### Core action (unitsync-core)

- Confirm the app reads `DATABASE_URL` exclusively (e.g. `pg`/Prisma) and accepts
  `sslmode=require`.
- Confirm the database name and application role/user (infra assumes db `unitsync`,
  user `app` — adjust here if different).

## 7. SSM config parameters (`/us/<slug>/backend/config/<NAME>`)

Created as non-secret config (names owned by IaC; values are plain config):

- `BASE_DOMAIN=stg.unitsync.one`
- `MULTI_SOCIETY_HOSTING=1`
- `AWS_REGION=ap-south-1`
- `NODE_ENV=production`
- Bucket names: `MEDIA_BUCKET`, `BULK_UPLOAD_UPLOADS_BUCKET`,
  `BULK_UPLOAD_REPORTS_BUCKET`
- Every `*_STORAGE_MODE` flipped to the **S3** mode (they default to local disk;
  see core §14.3/G3). **Core action:** provide the full list of `*_STORAGE_MODE`
  var names and their S3-mode values; infra currently encodes
  `BULK_UPLOAD_STORAGE_MODE` and leaves a documented slot for the rest.
- Public-URL / CORS vars (core §14.4). **Core action:** provide exact names.
- `DNS_PROVISIONING_ENABLED=false`
- `S3_ENDPOINT` is **never set** (removed). AWS SDK derives the regional S3
  endpoint; a custom `S3_ENDPOINT` would break SigV4/presigning against real S3.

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
