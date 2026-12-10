#!/usr/bin/env python3
"""Create or update the UnitSync Billing and Cost Management dashboard.

Requires:
  - AWS CLI v2 with bcm-dashboards support
  - Management account credentials (default profile: unitsync-management-admin)
  - Cost Explorer enabled on the management account

Usage:
  aws sso login --profile unitsync-management-admin
  ./scripts/setup-unitsync-cost-dashboard.py
  ./scripts/setup-unitsync-cost-dashboard.py --profile unitsync-management-admin
"""

from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys
import uuid
from typing import Any

DASHBOARD_NAME = "UnitSync-Cost-Overview"
DASHBOARD_DESCRIPTION = (
    "UnitSync org cost KPIs for account, service, region, staging trend, and forecast"
)
REGION = "us-east-1"



def widget_id() -> str:
    return uuid.uuid4().hex


def relative_range(start: str, end: str = "P0D") -> dict[str, Any]:
    return {
        "startTime": {"type": "RELATIVE", "value": start},
        "endTime": {"type": "RELATIVE", "value": end},
    }


def cost_widget(
    title: str,
    description: str,
    *,
    width: int,
    height: int,
    horizontal_offset: int,
    metrics: list[str],
    granularity: str,
    time_range: dict[str, Any] | None = None,
    group_by: list[dict[str, str]] | None = None,
    filter_expr: dict[str, Any] | None = None,
    visual: str = "LINE",
    graph_key: str = "default",
) -> dict[str, Any]:
    query: dict[str, Any] = {
        "metrics": metrics,
        "timeRange": time_range
        or relative_range("P6M" if granularity == "MONTHLY" else "P3M"),
        "granularity": granularity,
    }
    if group_by:
        query["groupBy"] = group_by
    if filter_expr:
        query["filter"] = filter_expr

    return {
        "id": widget_id(),
        "title": title,
        "description": description,
        "width": width,
        "height": height,
        "horizontalOffset": horizontal_offset,
        "configs": [
            {
                "queryParameters": {"costAndUsage": query},
                "displayConfig": {"graph": {graph_key: {"visualType": visual}}},
            }
        ],
    }


def dashboard_payload() -> dict[str, Any]:
    workload_accounts_filter = {
        "dimensions": {
            "key": "LINKED_ACCOUNT",
            "values": [
                os.environ["UNITSYNC_SHARED_ACCOUNT_ID"],
                os.environ["UNITSYNC_STAGING_ACCOUNT_ID"],
                os.environ["UNITSYNC_PRODUCTION_ACCOUNT_ID"],
            ],
            "matchOptions": ["EQUALS"],
        }
    }
    staging_filter = {
        "dimensions": {
            "key": "LINKED_ACCOUNT",
            "values": [os.environ["UNITSYNC_STAGING_ACCOUNT_ID"]],
            "matchOptions": ["EQUALS"],
        }
    }
    region_filter = {
        "dimensions": {
            "key": "REGION",
            "values": ["ap-south-1", "us-east-1"],
            "matchOptions": ["EQUALS"],
        }
    }

    return {
        "name": DASHBOARD_NAME,
        "description": DASHBOARD_DESCRIPTION,
        "widgets": [
            cost_widget(
                "Monthly spend by account",
                "Shared, staging, and production linked accounts",
                width=6,
                height=7,
                horizontal_offset=0,
                metrics=["UnblendedCost"],
                granularity="MONTHLY",
                group_by=[{"type": "DIMENSION", "key": "LINKED_ACCOUNT"}],
                filter_expr=workload_accounts_filter,
                visual="STACK",
                graph_key="accountSpend",
            ),
            cost_widget(
                "Monthly spend by service",
                "Top AWS services driving UnitSync cost",
                width=6,
                height=7,
                horizontal_offset=0,
                metrics=["UnblendedCost"],
                granularity="MONTHLY",
                group_by=[{"type": "DIMENSION", "key": "SERVICE"}],
                filter_expr=workload_accounts_filter,
                visual="STACK",
                graph_key="serviceSpend",
            ),
            cost_widget(
                "Daily spend trend",
                "Last 3 months daily unblended cost for workload accounts",
                width=6,
                height=7,
                horizontal_offset=0,
                metrics=["UnblendedCost"],
                granularity="DAILY",
                time_range=relative_range("P3M"),
                filter_expr=workload_accounts_filter,
                visual="LINE",
                graph_key="dailyTrend",
            ),
            cost_widget(
                "Staging daily spend",
                "Staging account daily cost vs 100 USD monthly budget",
                width=6,
                height=7,
                horizontal_offset=0,
                metrics=["UnblendedCost"],
                granularity="DAILY",
                time_range=relative_range("P3M"),
                filter_expr=staging_filter,
                visual="LINE",
                graph_key="stagingDaily",
            ),
            cost_widget(
                "Spend by region",
                "Primary ap-south-1 and us-east-1 for CloudFront and ACM",
                width=6,
                height=7,
                horizontal_offset=0,
                metrics=["UnblendedCost"],
                granularity="MONTHLY",
                group_by=[{"type": "DIMENSION", "key": "REGION"}],
                filter_expr={"and": [workload_accounts_filter, region_filter]},
                visual="BAR",
                graph_key="regionSpend",
            ),
            cost_widget(
                "Monthly blended cost",
                "Six month blended cost trend for workload accounts",
                width=6,
                height=7,
                horizontal_offset=0,
                metrics=["BlendedCost"],
                granularity="MONTHLY",
                filter_expr=workload_accounts_filter,
                visual="LINE",
                graph_key="blendedTrend",
            ),
        ],
    }


def aws_json(args: list[str]) -> dict[str, Any]:
    result = subprocess.run(args, check=True, capture_output=True, text=True)
    return json.loads(result.stdout or "{}")


def find_dashboard_arn(profile: str) -> str | None:
    data = aws_json(
        [
            "aws",
            "bcm-dashboards",
            "list-dashboards",
            "--region",
            REGION,
            "--profile",
            profile,
            "--output",
            "json",
        ]
    )
    for dashboard in data.get("dashboards", []):
        if dashboard.get("name") == DASHBOARD_NAME:
            return dashboard.get("arn")
    return None


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--profile",
        default="unitsync-management-admin",
        help="AWS CLI profile for the management account",
    )
    args = parser.parse_args()

    payload = dashboard_payload()
    existing_arn = find_dashboard_arn(args.profile)

    if existing_arn:
        update_payload = {"arn": existing_arn, **payload}
        result = aws_json(
            [
                "aws",
                "bcm-dashboards",
                "update-dashboard",
                "--region",
                REGION,
                "--profile",
                args.profile,
                "--cli-input-json",
                json.dumps(update_payload),
            ]
        )
        action = "updated"
        arn = result.get("arn", existing_arn)
    else:
        result = aws_json(
            [
                "aws",
                "bcm-dashboards",
                "create-dashboard",
                "--region",
                REGION,
                "--profile",
                args.profile,
                "--cli-input-json",
                json.dumps(payload),
            ]
        )
        action = "created"
        arn = result["arn"]

    print(f"Dashboard {action}: {arn}")
    print(
        "Console: https://console.aws.amazon.com/costmanagement/home#/dashboards/"
        + arn.rsplit("/", 1)[-1]
    )
    print(
        "Note: add the AWS Budgets predefined widget in the console if you want "
        "budget-vs-actual tiles; the bcm-dashboards API does not expose budgets widgets yet."
    )
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except subprocess.CalledProcessError as exc:
        print(exc.stderr or exc.stdout or str(exc), file=sys.stderr)
        raise SystemExit(exc.returncode) from exc
