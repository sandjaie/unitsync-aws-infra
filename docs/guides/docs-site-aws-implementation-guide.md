# Docs Site AWS Implementation Guide

**Status:** Staging infra applied (2026-07-05); content deploy pending  
**Date:** 2026-06-20 (updated 2026-07-05)  
**Core app path:** `~/dev/unitsync/docs-site`  
**Staging URL:** `docs-site.stg.unitsync.one`  
**Production URL:** `docs-site.unitsync.one`

`docs.stg.unitsync.one` is a **different application** hosted on Cloudflare Pages. It is not managed by this repo and does not use the AWS ACM certs below.

## Decision

The UnitSync docs site is a Docusaurus app. It builds static HTML, CSS, JavaScript, and search assets into `docs-site/build`, so the AWS runtime should be:

```text
S3 private bucket -> CloudFront -> Route 53 alias
```

Do not run the docs site as a long-lived ECS/Fargate service unless it later needs server-side rendering, private server logic, or request-time APIs.

A container image is optional for CI build consistency. If created in the core repo, use it to build the static artifact, then publish `docs-site/build/` to S3. Do not keep that container running for the docs runtime.

## Target Setup

| Concern | Staging | Production |
| --- | --- | --- |
| Domain | `docs-site.stg.unitsync.one` | `docs-site.unitsync.one` |
| Build command | `npm run docs:build` | `npm run docs:build` |
| Artifact path | `docs-site/build/` | `docs-site/build/` |
| Runtime | S3 + CloudFront | S3 + CloudFront |
| Certificate region | `us-east-1` | `us-east-1` |
| DNS owner | Shared AWS account | Shared AWS account |
| Workload owner | Staging AWS account | Production AWS account |

## Phase 1: Core App Build Contract

1. Keep `docs-site` as a Docusaurus static site.
2. Confirm `npm run docs:build` creates `docs-site/build/index.html`.
3. Make sure the Docusaurus `url` and `baseUrl` support root hosting at `/`.
4. Add environment-specific build config only if the docs site needs different public URLs.
5. Produce one deployable artifact: the contents of `docs-site/build/`.

Acceptance checks:

```bash
cd ~/dev/unitsync
npm run docs:build
test -f docs-site/build/index.html
```

## Phase 2: Infra Scaffold Contract

1. Add `docs_domain_name` to each environment:
   - staging: `docs-site.stg.unitsync.one`
   - production: `docs-site.unitsync.one`
2. Add a docs ACM certificate output in the `certificates` stack.
3. Add a docs S3 + CloudFront instance in the `frontend-docs` stack.
4. Output docs DNS targets for the shared-account DNS stack.
5. Keep production scaffolded but do not apply production until approved.

Expected resource names:

```text
us-stg-ap-south-1-s3-docs-gbl-01
us-stg-ap-south-1-cloudfront-docs-gbl-01
us-stg-us-east-1-certificate-docs-gbl-01
```

## Phase 3: Certificate and DNS

1. Create the docs ACM certificate in `us-east-1` (not `ap-south-1` — CloudFront requirement).
2. Publish ACM DNS validation records from the shared Route 53 account.
3. Create the CloudFront distribution after the certificate is issued.
4. Publish `docs-site.stg.unitsync.one` as an alias to the docs CloudFront distribution.
5. Repeat for production only during the approved production rollout.

**Hostname rename (2026-07-02):** AWS docs moved from `docs.stg.unitsync.one` to
`docs-site.stg.unitsync.one`. Re-apply `certificates` when `docs_domain_name`
changes; the old `docs.stg` ACM cert is not used by Cloudflare.

**Staging status (2026-07-05, done):** docs cert issued for `docs-site.stg.unitsync.one`
in `us-east-1`; `frontend-docs` applied; Route 53 alias live. See
`envs/staging/frontend-docs/README.md` for bucket and distribution IDs.

Important boundary:

- Workload accounts create CloudFront and output targets.
- Shared account owns Route 53 records.

## Phase 4: Staging Deploy

1. ~~Apply or update the staging `certificates` stack.~~ — done (2026-07-05).
2. ~~Complete DNS validation in the shared account.~~ — done.
3. ~~Apply or update the staging `frontend-docs` stack.~~ — done.
4. Build the docs site from the core repo.
5. Sync `docs-site/build/` to the staging docs S3 bucket.
6. Create a CloudFront invalidation for changed docs pages.

Deploy command shape:

```bash
cd ~/dev/unitsync
npm run docs:build
aws s3 sync docs-site/build/ s3://us-stg-ap-south-1-s3-docs-gbl-01/ --delete --profile unitsync-staging-admin
aws cloudfront create-invalidation --distribution-id EEXAMPLEDOCS01 --paths "/*" --profile unitsync-staging-admin
aws cloudfront create-invalidation --distribution-id <docs_distribution_id> --paths "/*"
```

## Phase 5: Staging Verification

1. Open `https://docs-site.stg.unitsync.one`.
2. Confirm deep links load directly, not only through client navigation.
3. Confirm `404.html` is served correctly.
4. Confirm static assets load with cache-friendly headers.
5. Confirm no private S3 object is publicly readable except through CloudFront.
6. Confirm CloudFront uses the `docs-site.stg.unitsync.one` certificate.

## Phase 6: Production Rollout

1. Tag the infra module version after staging is verified.
2. Point production `module_ref` to the reviewed tag.
3. Plan production `certificates` and `frontend-docs`.
4. Create production certificate validation records in the shared account.
5. Apply production only after explicit approval.
6. Build and sync the production docs artifact.
7. Verify `https://docs-site.unitsync.one`.

## Future Options

Use a container runtime only if one of these becomes true:

- The docs site needs request-time authentication.
- The docs site needs server-rendered dynamic pages.
- The docs site must call private services from server-side code.
- The docs site needs runtime-only secrets.

Until then, S3 + CloudFront is simpler, cheaper, and operationally cleaner.
