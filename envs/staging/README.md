# Staging (`stg`)

> **Retired on 23 October 2026:** Paid staging application resources and the remote-state bucket were deleted. Free foundations and the shared website/email DNS zone were retained. The deployment and pause/resume instructions below are historical. See the [teardown record](../../README.md#project-retired--teardown-on-23-october-2026); do not redeploy without a new explicit request.

Terragrunt stacks for the **unitsync-staging** account (`928747699841`). State bucket: `us-tfstate-stg-ap-south-1-reg-01`.

Domain: `stg.unitsync.one` (see `env.hcl` for API, CAC, platform, and docs hostnames).

## Prerequisites

1. Bootstrap the staging state bucket (`bootstrap/` with `staging.tfvars.example`).
2. Apply `envs/shared/registry` so `backend-service` can pull images from shared ECR.

## Apply order

Apply stacks in dependency order. Frontend stacks (`frontend-cac`, `frontend-platform`, `frontend-docs`) can run in parallel after `certificates`.

```text
network
  -> certificates
  -> postgres, cache, storage, messaging, app-config   (parallel after network; certificates independent)
  -> ingress                                            (needs network + certificates)
  -> backend-service                                    (needs all of the above + shared registry)
  -> frontend-cac, frontend-platform, frontend-docs     (need certificates; parallel with each other)
  -> observability                                      (needs backend-service + ingress)
```

Before the first backend rollout, run the one-shot Flyway migration task against RDS and gate the service apply on success. See [aws-staging-decisions.md](../../docs/design/aws-staging-decisions.md) (decision G5).

## Stacks

<!-- BEGIN_ENV_STACK_INDEX -->
| Stack | README |
| --- | --- |
| `app-config` | [app-config/README.md](app-config/README.md) |
| `backend-service` | [backend-service/README.md](backend-service/README.md) |
| `cache` | [cache/README.md](cache/README.md) |
| `certificates` | [certificates/README.md](certificates/README.md) |
| `frontend-cac` | [frontend-cac/README.md](frontend-cac/README.md) |
| `frontend-docs` | [frontend-docs/README.md](frontend-docs/README.md) |
| `frontend-platform` | [frontend-platform/README.md](frontend-platform/README.md) |
| `github-oidc` | [github-oidc/README.md](github-oidc/README.md) |
| `github-oidc-app-deploy` | [github-oidc-app-deploy/README.md](github-oidc-app-deploy/README.md) |
| `ingress` | [ingress/README.md](ingress/README.md) |
| `messaging` | [messaging/README.md](messaging/README.md) |
| `network` | [network/README.md](network/README.md) |
| `observability` | [observability/README.md](observability/README.md) |
| `postgres` | [postgres/README.md](postgres/README.md) |
| `storage` | [storage/README.md](storage/README.md) |
<!-- END_ENV_STACK_INDEX -->

## Cost pause (soft)

When staging is idle, soft-pause ECS (desired count 0) and stop RDS without destroying stacks:

```bash
aws sso login --profile unitsync-staging-admin
./scripts/env-cost-pause.sh status --env staging
./scripts/env-cost-pause.sh down --env staging
./scripts/env-cost-pause.sh up --env staging
```

Omit flags for interactive menus. Use `--yes` to skip confirmations.

Does **not** stop ALB or ElastiCache billing. Stopped RDS auto-restarts after 7 days. Pause is outside Terraform — a later `terragrunt apply` on `backend-service` restores `desired_count >= 1`. See [cost-pause design](../../docs/superpowers/specs/2026-07-18-staging-cost-pause-design.md).

## Further reading

- [AWS architecture implementation guide](../../docs/guides/aws-architecture-implementation-guide.md)
- [Staging decisions](../../docs/design/aws-staging-decisions.md)
- [Component inventory](../../docs/design/aws-component-inventory.md)
