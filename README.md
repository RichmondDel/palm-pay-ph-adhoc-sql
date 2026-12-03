# Ad-hoc SQL (repo-root scripts)

Small standalone **MaxCompute (ODPS) SQL** files that currently sit at the root of
`Dataworks Query` (not inside a project folder). You can either publish them as this
small repo, or move each one into its matching project.

## Contents

| File | Purpose | Recommended project |
|---|---|---|
| `duplicate_phone_report.sql` | Duplicate phone / cross-entity linkage report | `Phone_Duplicate_Report` |
| `phone_number_cleaned.sql` | Normalized phone-number table | `Phone_Duplicate_Report` |
| `phone_lookup.sql` | Single-value multi-mode lookup (phone / order / agent / dealer / customer) | `Anti Fraud Request Scripts` |
| `order_list_fpd_spd.sql` | FPD / SPD order list | `Collections` or Risk project |
| `velocity_checker.sql` | 24h application velocity checker (anti-fraud) | `Velocity Report` |
| `approval_rate_monitor.sql` | Daily approval/rejection rate by region → area → shop | `Velocity Report` |
| `shop_activity_check.sql` | Shop list with latest application activity | keep here or `Velocity Report` |

## Tech stack

- MaxCompute / ODPS SQL (Alibaba Cloud DataWorks)

## Recommendation

Prefer moving each file into its "recommended project" folder so every script lives
next to its related work. Only create this repo if you want to keep the root files
together.

## GitHub repo

Suggested name: `palm-pay-ph-adhoc-sql`

Publish steps: see the parent `Github Publish reports/README.md` (sections 3–4).
