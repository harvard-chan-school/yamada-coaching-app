#!/usr/bin/env python3
"""Generate a Swift API operation catalog from backend OpenAPI contract snapshot."""

from __future__ import annotations

import argparse
import json
import re
from pathlib import Path
from typing import Any


def _to_case_name(method: str, path: str) -> str:
    normalized = f"{method.lower()}_{path.strip('/')}"
    normalized = normalized.replace("{", "_").replace("}", "")
    normalized = normalized.replace("/", "_").replace("-", "_").replace(".", "_")
    normalized = re.sub(r"_+", "_", normalized).strip("_")
    if not normalized:
        normalized = "root"
    if normalized[0].isdigit():
        normalized = f"op_{normalized}"
    return normalized


def _load_snapshot(path: Path) -> dict[str, Any]:
    payload = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(payload, dict):
        raise ValueError("snapshot must be an object")
    operations = payload.get("operations")
    if not isinstance(operations, dict):
        raise ValueError("snapshot.operations must be an object")
    return payload


def _render_swift(snapshot: dict[str, Any]) -> str:
    operations = snapshot["operations"]
    entries: list[tuple[str, str, str]] = []
    for op_id, operation in sorted(operations.items()):
        if not isinstance(op_id, str) or not isinstance(operation, dict):
            continue
        method = operation.get("method")
        path = operation.get("path")
        if not isinstance(method, str) or not isinstance(path, str):
            continue
        entries.append((op_id, method.upper(), path))

    lines: list[str] = []
    lines.append("import Foundation")
    lines.append("")
    lines.append("/// Generated from backend OpenAPI contract snapshot.")
    lines.append("/// Do not edit manually. Regenerate via scripts/generate_api_operation_catalog.py.")
    lines.append("enum APIOperationCatalog {")
    lines.append(
        f"  static let schemaVersion = \"{snapshot.get('schema_version', 'unknown')}\""
    )
    lines.append(f"  static let operationCount = {len(entries)}")
    lines.append("")
    lines.append("  static let all: [APIOperationDescriptor] = [")
    for index, (op_id, method, path) in enumerate(entries):
        suffix = "," if index < len(entries) - 1 else ""
        lines.append("    APIOperationDescriptor(")
        lines.append(f"      id: \"{op_id}\",")
        lines.append(f"      method: \"{method}\",")
        lines.append(f"      path: \"{path}\"")
        lines.append(f"    ){suffix}")
    lines.append("  ]")
    lines.append("")
    lines.append("  static let byId: [String: APIOperationDescriptor] = {")
    lines.append("    var map: [String: APIOperationDescriptor] = [:]")
    lines.append("    for item in all {")
    lines.append("      map[item.id] = item")
    lines.append("    }")
    lines.append("    return map")
    lines.append("  }()")
    lines.append("}")
    lines.append("")
    lines.append("struct APIOperationDescriptor: Sendable, Hashable {")
    lines.append("  let id: String")
    lines.append("  let method: String")
    lines.append("  let path: String")
    lines.append("")
    lines.append("  var caseName: String {")
    lines.append("    // Deterministic identifier for code-generated adapters.")
    lines.append("    let normalized = \"\\(method.lowercased())_\\(path)\"")
    lines.append("      .replacingOccurrences(of: \"/\", with: \"_\")")
    lines.append("      .replacingOccurrences(of: \"-\", with: \"_\")")
    lines.append("      .replacingOccurrences(of: \"{\", with: \"_\")")
    lines.append("      .replacingOccurrences(of: \"}\", with: \"\")")
    lines.append("    return normalized")
    lines.append("  }")
    lines.append("}")
    lines.append("")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--snapshot",
        default="md_files/contracts/openapi_contract_baseline.json",
    )
    parser.add_argument(
        "--out",
        default="YamadaCoachApp/Core/Networking/Generated/APIOperationCatalog.generated.swift",
    )
    args = parser.parse_args()

    snapshot = _load_snapshot(Path(args.snapshot))
    rendered = _render_swift(snapshot)

    out_path = Path(args.out)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(rendered + "\n", encoding="utf-8")

    print(
        f"[api-catalog] generated {out_path} with "
        f"{snapshot.get('operation_count', 'unknown')} operations"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
