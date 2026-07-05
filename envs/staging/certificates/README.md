# certificates (staging)

ACM certificates for the API ALB (`ap-south-1`) and CloudFront frontends (`us-east-1`).

Domains from `env.hcl`: `api.stg.unitsync.one`, `*.stg.unitsync.one`, `platform.stg.unitsync.one`, `docs-site.stg.unitsync.one`.

**ACM regions:** the API cert is in `ap-south-1` (ALB). CloudFront certs (CAC wildcard, platform admin, docs site) are in **`us-east-1`** — open that region in the ACM console; `ap-south-1` lists only `api.stg.unitsync.one`.

DNS validation records must be published in the **shared-account** Route 53 hosted zone using `certificate_validation_options` after apply.

### Registrar cutover (Namecheap → Route 53)

**Status (2026-07-01, done):** Nameservers for `unitsync.one` were switched at Namecheap to the shared-account Route 53 hosted zone (`Z05283552HR935E24242D`) and fully propagated the same day (confirmed `NS_FULLY_SWITCHED` against 8.8.8.8/1.1.1.1/9.9.9.9). Staging ACM certificates reached `ISSUED` after DNS validation. `unitsync.one` also hosts the live marketing site (Vercel) and company email (Zoho + Resend/SES); those Namecheap records were replicated into the Route 53 zone so the cutover is safe. Zoho (inbound mail) SPF lives at the apex and Resend (outbound app mail, via SES) SPF lives at the `send` subdomain, so there is no duplicate-SPF-per-host conflict:

| Type | Name | Purpose |
| --- | --- | --- |
| `A` | `unitsync.one` | Vercel landing page |
| `MX` | `unitsync.one` | Zoho Mail |
| `TXT` | `unitsync.one` | Zoho SPF + domain verification |
| `CNAME` | `www.unitsync.one` | Vercel landing page |
| `TXT` | `_dmarc.unitsync.one` | DMARC policy |
| `TXT` | `zmail._domainkey.unitsync.one` | Zoho DKIM key |
| `MX` | `send.unitsync.one` | Resend/SES bounce feedback |
| `TXT` | `send.unitsync.one` | Resend SPF (`amazonses.com`) |
| `TXT` | `resend._domainkey.unitsync.one` | Resend DKIM key |

### Docs hostname and certificate

On 2026-07-02 the AWS docs frontend hostname changed from `docs.stg.unitsync.one` to `docs-site.stg.unitsync.one`. `docs.stg.unitsync.one` remains on Cloudflare Pages (different app; Cloudflare terminates TLS). Re-apply this stack whenever `docs_domain_name` changes, publish the new `docs` validation CNAME in the shared zone, and wait for `ISSUED` before applying `frontend-docs`. **Status (2026-07-05, done):** docs cert re-issued for `docs-site.stg.unitsync.one` in `us-east-1`.

**Pre-AWS staging bridge (completed, decided 2026-07-01):** during the nameserver cutover, temporary Route 53 bridge records pointed `*.stg.unitsync.one` at the former DigitalOcean droplet and `docs.stg.unitsync.one` at Cloudflare Pages so staging stayed reachable while NS propagated. The DigitalOcean droplet has been decommissioned; staging tenant CAC, platform admin, and API now run on this AWS stack. App aliases are published by `ingress`/`frontend-cac`/`frontend-platform`/`frontend-docs` in the shared-account Route 53 zone.

Staging ACM certificates are `ISSUED`.

Route 53 nameservers (set at Namecheap):

```text
ns-1316.awsdns-36.org
ns-2024.awsdns-61.co.uk
ns-56.awsdns-07.com
ns-697.awsdns-23.net
```

Cutover checklist: (1) ~~copy any still-needed Namecheap records into the shared hosted zone~~ — done, see tables above, (2) ~~set custom nameservers at Namecheap to the 4 values above~~ — done, (3) ~~verify with `dig +short NS unitsync.one` until fully propagated~~ — done, (4) ~~wait for ACM `ISSUED`~~ — done, all certificates issued, (5) ~~publish staging app alias records from `ingress` and frontend outputs (replacing the temporary bridge records above)~~ — done via `ingress`/`frontend-cac`/`frontend-platform`/`frontend-docs` apply (shared-account Route 53). See [aws-staging-decisions.md](../../../docs/design/aws-staging-decisions.md) §2.

<!-- BEGIN_STACK_DOCS -->
## Depends on

None.

## Downstream

`frontend-cac`, `frontend-docs`, `frontend-platform`, `ingress`.

## Outputs

| Output | Description |
| --- | --- |
| `admin_certificate_arn` | ACM certificate ARN in us-east-1 for the Platform Admin CloudFront distribution. |
| `api_certificate_arn` | ACM certificate ARN for the API ALB listener. |
| `cac_certificate_arn` | ACM certificate ARN in us-east-1 for the CAC CloudFront distribution. |
| `certificate_validation_options` | DNS validation records for each certificate, to be published in the shared hosted zone. |
| `docs_certificate_arn` | ACM certificate ARN in us-east-1 for the docs CloudFront distribution. |

## Apply

```bash
cd envs/staging/certificates
terragrunt plan
terragrunt apply
```

## Live values

```bash
terragrunt output
```

Do not commit output snapshots. See [aws-architecture-implementation-guide.md](../../../docs/guides/aws-architecture-implementation-guide.md).
<!-- END_STACK_DOCS -->
