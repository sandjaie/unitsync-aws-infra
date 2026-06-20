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
- Avoid NAT Gateway unless the private-subnet design requires it.
- Keep traffic assumptions low until real usage data exists.

Expected monthly budget:

| Scenario | Expected monthly cost |
| --- | ---: |
| Staging only, low traffic, no NAT Gateway | `$65-$90` |
| Production only, low traffic, no NAT Gateway | `$80-$130` |
| Staging + production, low traffic, no NAT Gateway | `$130-$180` |
| Add one NAT Gateway per environment | add roughly `$35-$70` per env |
| Add two NAT Gateways per environment | add roughly `$70-$140` per env |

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
- CAC and Platform Admin served from S3 + CloudFront.
- Low CloudFront/S3/SQS/ECR usage.
- CloudWatch logs retained for a short period.
- No NAT Gateway.

| Component | Monthly estimate | Notes |
| --- | ---: | --- |
| ALB | `$16-$25` | Base hourly charge plus low LCU usage |
| ECS Fargate backend | `$7-$12` | One small task, 24x7 |
| RDS PostgreSQL | `$18-$25` | Micro class plus storage/backups |
| ElastiCache Valkey/Redis | `$14-$20` | One micro node |
| CloudWatch logs and alarms | `$2-$8` | Depends on log volume and alarm count |
| S3 buckets | `$1-$5` | Media, uploads, reports, SPA origins, low storage |
| CloudFront | `$0-$5` | Low traffic; free tier may reduce this |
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

Production should use the same component shape, but production traffic, backup retention, log volume, and data growth will usually be higher.

Expected low-traffic production total:

```text
$80-$130/month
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

For day-one staging, prefer avoiding NAT Gateway unless the security posture explicitly requires private-only Fargate. If private Fargate is required, compare NAT Gateway against VPC endpoints for ECR, SSM, CloudWatch Logs, S3, and SQS.

## Cost Control Rules

Day-one rules:

- Do not apply production until explicitly approved.
- Do not create NAT Gateway by default.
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

