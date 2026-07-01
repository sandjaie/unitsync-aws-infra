# certificates (staging)

ACM certificates for the API ALB (`ap-south-1`) and CloudFront frontends (`us-east-1`).

Domains from `env.hcl`: `api.stg.unitsync.one`, `*.stg.unitsync.one`, `platform.stg.unitsync.one`, `docs.stg.unitsync.one`.

DNS validation records must be published in the **shared-account** Route 53 hosted zone using `certificate_validation_options` after apply.

### Registrar cutover deferred (Namecheap → Route 53)

**Status (2026-07-01):** `unitsync.one` nameservers still point at **Namecheap** (`dns1.registrar-servers.com`, `dns2.registrar-servers.com`). The shared-account Route 53 hosted zone (`unitsync.one`, `Z05283552HR935E24242D`) exists, and ACM validation CNAMEs for this stack are already published in that zone. `unitsync.one` also hosts the live marketing site (Vercel) and company email (Zoho); its Namecheap records were replicated into the Route 53 zone so the NS cutover is safe. Zoho (inbound mail) SPF lives at the apex and Resend (outbound app mail, via SES) SPF lives at the `send` subdomain, so there is no duplicate-SPF-per-host conflict:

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

ACM certificates remain `PENDING_VALIDATION` until public DNS actually delegates to Route 53 — replicating the records above does not change resolution by itself; the registrar NS flip is still required and is the only remaining manual step.

**Intentional deferral:** flip registrar nameservers **after** staging application deployment (step 14+), not before. Infra apply for `postgres`, `cache`, `storage`, `messaging`, and `app-config` can continue; `ingress` and frontends need **ISSUED** certificates and public DNS.

Route 53 nameservers (set at Namecheap when ready):

```text
ns-1316.awsdns-36.org
ns-2024.awsdns-61.co.uk
ns-56.awsdns-07.com
ns-697.awsdns-23.net
```

Cutover checklist: (1) ~~copy any still-needed Namecheap records into the shared hosted zone~~ — done, see table above, (2) set custom nameservers at Namecheap to the 4 values above, (3) verify with `dig +short NS unitsync.one`, (4) wait for ACM `ISSUED`, (5) publish staging app alias records from `ingress` and frontend outputs. See [aws-staging-decisions.md](../../../docs/design/aws-staging-decisions.md) §2.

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
