#!/usr/bin/env python3
"""Lightweight validator for agentic anomaly reports (schema contract checks)."""

from __future__ import annotations

import argparse
import json
from pathlib import Path


def _require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit(f"invalid report: {message}")


def _validate(path: Path) -> None:
    payload = json.loads(path.read_text(encoding="utf-8"))
    _require(isinstance(payload, dict), "top-level object is required")

    _require(payload.get("schema_version") == "agentic_anomaly_report_v1", "schema_version")
    _require(isinstance(payload.get("generated_at"), str), "generated_at")
    _require(isinstance(payload.get("seed"), str) and payload["seed"], "seed")

    runner = payload.get("runner")
    _require(isinstance(runner, dict), "runner")
    _require(isinstance(runner.get("name"), str) and runner["name"], "runner.name")
    _require(isinstance(runner.get("version"), str) and runner["version"], "runner.version")

    summary = payload.get("summary")
    _require(isinstance(summary, dict), "summary")
    for key in (
        "scenario_count",
        "anomaly_count",
        "critical_count",
        "high_count",
        "medium_count",
        "low_count",
    ):
        _require(isinstance(summary.get(key), int) and summary[key] >= 0, f"summary.{key}")

    scenarios = payload.get("scenarios")
    _require(isinstance(scenarios, list), "scenarios")
    for scenario in scenarios:
        _require(isinstance(scenario, dict), "scenario item object")
        _require(isinstance(scenario.get("id"), str) and scenario["id"], "scenario.id")
        _require(isinstance(scenario.get("screen"), str), "scenario.screen")
        _require(isinstance(scenario.get("mock_variant"), str), "scenario.mock_variant")
        artifacts = scenario.get("artifacts")
        _require(isinstance(artifacts, dict), "scenario.artifacts")
        _require(
            isinstance(artifacts.get("screenshot_before"), str),
            "scenario.artifacts.screenshot_before",
        )
        _require(isinstance(artifacts.get("log_path"), str), "scenario.artifacts.log_path")

    anomalies = payload.get("anomalies")
    _require(isinstance(anomalies, list), "anomalies")
    for anomaly in anomalies:
        _require(isinstance(anomaly, dict), "anomaly item object")
        _require(isinstance(anomaly.get("id"), str) and anomaly["id"], "anomaly.id")
        _require(
            isinstance(anomaly.get("scenario_id"), str) and anomaly["scenario_id"],
            "anomaly.scenario_id",
        )
        _require(
            anomaly.get("severity") in {"critical", "high", "medium", "low"},
            "anomaly.severity",
        )
        _require(
            anomaly.get("reproducibility") in {"always", "intermittent", "unknown"},
            "anomaly.reproducibility",
        )
        _require(
            isinstance(anomaly.get("summary"), str) and anomaly["summary"],
            "anomaly.summary",
        )
        _require(
            isinstance(anomaly.get("repro_command"), str) and anomaly["repro_command"],
            "anomaly.repro_command",
        )
        trace_links = anomaly.get("trace_links")
        _require(isinstance(trace_links, dict), "anomaly.trace_links")
        _require(
            isinstance(trace_links.get("screenshot"), str),
            "anomaly.trace_links.screenshot",
        )
        _require(
            isinstance(trace_links.get("log_path"), str),
            "anomaly.trace_links.log_path",
        )


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--report", required=True, help="Path to anomaly report json.")
    args = parser.parse_args()
    _validate(Path(args.report))
    print(f"[agentic-report] validated {args.report}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
