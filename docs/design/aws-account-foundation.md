# UnitSync AWS Account Foundation

**Status:** Account foundation partially completed

**Date:** 2026-06-23

## Recommended Account Model

Use AWS Organizations with four accounts. These accounts have been created in the UnitSync AWS Organization:

| Account name          | Account ID     | Root email                          |
| --------------------- | -------------- | ----------------------------------- |
| `unitsync-management` | `793477409586` | `sandjaie.ravi@unitsync.one`        |
| `unitsync-shared`     | `494506752611` | `sandjaie.ravi+shared@unitsync.one` |
| `unitsync-staging`    | `928747699841` | `sandjaie.ravi+stg@unitsync.one`    |
| `unitsync-production` | `982503294631` | `sandjaie.ravi+prod@unitsync.one`   |

This is more setup than a single account, but the account boundary is the strongest protection against accidental production damage. It also keeps state, IAM roles, service quotas, budgets, and data isolated by environment.

## Account Responsibilities

| Account    | Purpose                                                                                                        |
| ---------- | -------------------------------------------------------------------------------------------------------------- |
| Management | AWS Organizations, billing, IAM Identity Center, organization-level controls                                   |
| Shared     | Route 53 hosted zone, shared ECR repository, future central audit/log archive, cross-account shared primitives |
| Staging    | All `stg` workload resources and staging state                                                                 |
| Production | All `prod` workload resources and production state                                                             |

No application workloads should run in the management account.

## Root User Email Convention

AWS requires a unique root user email per account. UnitSync uses `@unitsync.one` plus addressing so all root mail delivers to one inbox while each account keeps a distinct root identity.

| Account    | Root email                          |
| ---------- | ----------------------------------- |
| Management | `sandjaie.ravi@unitsync.one`        |
| Shared     | `sandjaie.ravi+shared@unitsync.one` |
| Staging    | `sandjaie.ravi+stg@unitsync.one`    |
| Production | `sandjaie.ravi+prod@unitsync.one`   |

Sign up the management account first with `sandjaie.ravi@unitsync.one`, then create member accounts in AWS Organizations with the `+shared`, `+stg`, and `+prod` addresses.

Daily operator access should use IAM Identity Center with user `sandjaie.ravi` and email `sandjaie.ravi@unitsync.one`, not the root users. The AWS access portal URL is `https://d-9f675509dc.awsapps.com/start/#/`. Root credentials are break-glass only: enable MFA on every root user, do not create root access keys, and store each root password in a password manager.

If plus addressing stops working on the mail host, replace the member-account addresses with dedicated aliases such as `aws-shared@unitsync.one` that forward to the same inbox.

## Initial Setup Checklist

1. Create or choose the AWS management account.
2. Enable MFA on the root user.
3. Remove or avoid root access keys.
4. Create an AWS Organization.
5. Create the shared, staging, and production member accounts.
6. Set account alternate contacts for billing, operations, and security.
7. Enable IAM Identity Center. **Completed.**
8. Create Identity Center user `sandjaie.ravi` with email `sandjaie.ravi@unitsync.one`. **Completed.**
9. Create Identity Center groups:
   - `UnitSyncAdmins`
   - `UnitSyncPowerUsers`
   - `UnitSyncReadOnly`
10. Create permission sets: `AdministratorAccess`, `PowerUserAccess`, and `ReadOnlyAccess`.
11. Assign admin access only to the management, shared, and staging accounts at first.
12. Add production admin access only when production apply is explicitly approved.
13. Enable AWS Budgets per workload account.
14. Enable CloudTrail organization trails.
15. Enable default EBS encryption in workload accounts.
16. Configure AWS CLI SSO profiles for each account.

## Bootstrap Per Account

Each infrastructure account should have its own state backend resources. Bootstrap shared and production early even if production workload resources are not applied yet:

```text
us-tfstate-shared-ap-south-1-reg-01
us-tfstate-stg-ap-south-1-reg-01
us-tfstate-prod-ap-south-1-reg-01
```

The bootstrap stack creates:

- S3 state bucket.
- KMS key for state encryption.
- S3 public access block.
- Bucket versioning.
- GitHub OIDC provider.
- CI plan role.

Use separate GitHub OIDC roles per account:

```text
us-stg-ap-south-1-iam-role-ci-plan-reg-01
us-prod-ap-south-1-iam-role-ci-plan-reg-01
```

Production should not get a CI apply role during the initial build. Production applies remain local, manual, and explicit.

## DNS Ownership

The primary hosted zone belongs in the shared account. Workload accounts should create ALB and CloudFront resources and output their DNS targets, but they should not mutate the shared hosted zone directly.

Recommended flow:

1. Workload account stack creates ALB or CloudFront.
2. Workload account stack outputs the target name and hosted zone ID where applicable.
3. Shared-account DNS stack publishes `api`, `cac`, and `platform` records.
4. If subdomain delegation is preferred later, delegate `stg.unitsync.one` to the staging account explicitly and document the NS records.

## CLI Profile Convention

Recommended AWS CLI profile names:

```text
unitsync-mgmt-admin
unitsync-shared-admin
unitsync-stg-admin
unitsync-prod-readonly
unitsync-prod-admin
```

Use `unitsync-prod-admin` only for approved production planning/apply windows.

## Budget Guardrails

Create monthly budgets before applying infrastructure:

| Account    | Initial monthly budget                               |
| ---------- | ---------------------------------------------------- |
| Shared     | `$10`                                                |
| Staging    | `$100`                                               |
| Production | `$200` before launch, then revise after real traffic |

Add alerts at 50%, 80%, and 100%.

## Production Apply Guardrail

Production resources may be scaffolded in code, initialized, validated, and planned. Production resources must not be applied until:

1. The staging stack has been applied and smoke-tested.
2. Production `module_ref` points at a reviewed git tag.
3. Account, budget, DNS, backup, and rollback checks are complete.
4. The operator explicitly approves production apply.
