# UnitSync AWS Cost Plan

**Status:** Planning estimate  
**Date:** 2026-06-20  
**Primary region:** `ap-south-1`  
**Currency:** USD/month

This document estimates monthly AWS cost for the UnitSync AWS infrastructure plan. It is a planning estimate, not a billing guarantee. Before first apply, validate the final resource list in AWS Pricing Calculator.

## Current Cost Posture

Day-one intent:

- Apply `staging` first.
- Keep `production` fully scaffolded in code but not applied.
- Avoid NAT Gateway in staging by running Fargate tasks in public app subnets with ALB-only inbound access.
- Use NAT Gateway by default in production because production Fargate tasks run in private app subnets.
- Keep traffic assumptions low until real usage data exists.

Expected monthly budget:

| Scenario | Expected monthly cost |
| --- | ---: |
| Staging only, low traffic, public Fargate, no NAT Gateway | `$65-$90` |
| Production only, low traffic, private Fargate, one NAT Gateway | `$115-$200` |
| Staging + production, staging public Fargate and production NAT | `$180-$290` |
| Add one NAT Gateway per environment | add roughly `$35-$70` per env |
| Add two NAT Gateways per environment | add roughly `$70-$140` per env |
| Private Fargate with endpoint bundle | roughly `$70-$100` per env for common endpoints |

Recommended budgets:

| Account | Target budget | Alert threshold |
| --- | ---: | ---: |
| Shared | `$10` | `$15` |
| Staging | `$80` | `$100` |
| Production, before launch | `$100-$130` | `$200` |

Set budget alerts at 50%, 80%, and 100%.

## Staging Baseline Estimate

Assumptions:

- One ECS backend service.
- One tiny Fargate task running 24x7.
- One ALB.
- One RDS PostgreSQL micro instance with 20 GB storage.
- One ElastiCache Valkey/Redis micro node.
- Multi-tenant CAC, Platform Admin, and docs site served from S3 + CloudFront.
- Low CloudFront/S3/SQS/ECR usage.
- CloudWatch logs retained for a short period.
- No NAT Gateway. Backend Fargate tasks run in public app subnets with a security group that only allows inbound traffic from the ALB.

| Component | Monthly estimate | Notes |
| --- | ---: | --- |
| ALB | `$16-$25` | Base hourly charge plus low LCU usage |
| ECS Fargate backend | `$7-$12` | One small task, 24x7 |
| RDS PostgreSQL | `$18-$25` | Micro class plus storage/backups |
| ElastiCache Valkey/Redis | `$14-$20` | One micro node |
| CloudWatch logs and alarms | `$2-$8` | Depends on log volume and alarm count |
| S3 buckets | `$1-$5` | Media, uploads, reports, SPA origins, low storage |
| CloudFront | `$0-$5` | CAC, platform admin, docs site; low traffic may stay near free/low tiers |
| SQS + DLQ | `<$1` | WhatsApp outbound queue usage should be tiny initially |
| ECR | `<$1` | Small image repository |
| Route 53 hosted zone | `$0.50` | One hosted zone |
| KMS keys | `$1-$3` | Depends on number of customer-managed keys |
| ACM certificates | `$0` | Public ACM certs are free |
| AWS accounts | `$0` | Accounts have no base monthly charge |

Expected staging total:

```text
$65-$90/month
```

## Production Estimate

Production uses the same application component shape, but ECS tasks run in private app subnets and NAT Gateway egress is enabled by default. Production traffic, backup retention, log volume, and data growth will usually be higher.

Expected low-traffic production total with one NAT Gateway:

```text
$115-$200/month
```

Production should not be applied until staging has been smoke-tested and the production apply checklist is approved.

## Cost Drivers

The meaningful monthly cost drivers are:

1. ALB
2. RDS PostgreSQL
3. ElastiCache Valkey/Redis
4. ECS Fargate
5. NAT Gateway, if enabled
6. CloudWatch log volume
7. CloudFront data transfer after free/low usage tiers

The low-cost components are:

- SQS
- ECR
- SSM Parameter Store standard parameters
- ACM certificates
- Route 53 hosted zone
- Small S3 buckets

## NAT Gateway Decision

NAT Gateway is the largest optional cost lever.

If backend tasks run in public subnets with strict security groups:

```text
NAT Gateway cost = $0
```

If backend tasks run in private subnets and need outbound internet:

```text
one NAT Gateway per env = +~$35-$70/month
two NAT Gateways per env = +~$70-$140/month
```

For day-one staging, avoid NAT Gateway by placing Fargate tasks in public app subnets with public IPs and strict security groups.

For production, use private Fargate plus NAT Gateway by default. Private Fargate without NAT requires endpoints for ECR API, ECR Docker, S3, SSM, CloudWatch Logs, and SQS. Ten endpoints across staging and production can cost roughly `$70-$100/month`, which is often more than one NAT Gateway and still does not cover public third-party APIs such as Meta WhatsApp, payment providers, Sentry, or similar services.

## Cost Control Rules

Day-one rules:

- Do not apply production until explicitly approved.
- Do not create NAT Gateway in staging by default.
- Use one NAT Gateway in production unless a later production review chooses per-AZ NAT or endpoint-only egress.
- Use one ECS backend task initially.
- Keep RDS and cache at micro/small baseline sizes.
- Keep CloudWatch log retention short in staging.
- Add lifecycle rules to S3 buckets.
- Add ECR lifecycle policy to expire untagged images.
- Add budget alarms before applying long-running resources.
- Prefer standard SQS, not FIFO, unless strict ordering becomes necessary.
- Avoid WAF, RDS Proxy, Container Insights, and Multi-AZ until justified.

## Phase-B Cost Adders

These are intentionally deferred:

| Feature | Approximate cost impact |
| --- | ---: |
| RDS Multi-AZ | roughly doubles RDS instance cost |
| Redis/Valkey replication group | roughly doubles cache cost |
| NAT Gateway per AZ | `+$35-$70` per AZ/month |
| AWS WAF | base monthly charge plus rule/request charges |
| Container Insights | depends on metrics/log volume |
| RDS Proxy | hourly and connection-based charges |
| Cross-region backup replication | storage and transfer charges |

## Pricing Sources

Primary pricing references:

- AWS Elastic Load Balancing pricing: https://aws.amazon.com/elasticloadbalancing/pricing/
- AWS Fargate pricing: https://aws.amazon.com/fargate/pricing/
- AWS RDS pricing: https://aws.amazon.com/rds/pricing/
- AWS ElastiCache pricing: https://aws.amazon.com/elasticache/pricing/
- AWS S3 pricing: https://aws.amazon.com/s3/pricing/
- AWS CloudFront pricing: https://aws.amazon.com/cloudfront/pricing/
- AWS Route 53 pricing: https://aws.amazon.com/route53/pricing/
- AWS NAT Gateway pricing: https://docs.aws.amazon.com/vpc/latest/userguide/nat-gateway-pricing.html
