#!/usr/bin/env python3
"""Generate deterministic UI pairwise matrix cases from factor dimensions."""

from __future__ import annotations

import argparse
import itertools
import json
from pathlib import Path
from typing import Any


def _load_dimensions(path: Path) -> dict[str, list[str]]:
    payload = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(payload, dict):
        raise ValueError("dimensions json must be an object")

    factors = payload.get("factors")
    if not isinstance(factors, dict) or not factors:
        raise ValueError("factors must be a non-empty object")

    normalized: dict[str, list[str]] = {}
    for factor, values in sorted(factors.items()):
        if not isinstance(factor, str) or not factor:
            raise ValueError("factor names must be non-empty strings")
        if not isinstance(values, list) or not values:
            raise ValueError(f"factor {factor} must contain a non-empty list")

        normalized_values: list[str] = []
        for item in values:
            if not isinstance(item, str) or not item:
                raise ValueError(f"factor {factor} has an invalid value: {item!r}")
            normalized_values.append(item)
        normalized[factor] = normalized_values
    return normalized


def _all_required_pairs(
    factors: dict[str, list[str]],
) -> set[tuple[str, str, str, str]]:
    names = sorted(factors.keys())
    required: set[tuple[str, str, str, str]] = set()
    for left_index in range(len(names)):
        for right_index in range(left_index + 1, len(names)):
            left = names[left_index]
            right = names[right_index]
            for left_value in factors[left]:
                for right_value in factors[right]:
                    required.add((left, left_value, right, right_value))
    return required


def _pairs_covered_by_case(case: dict[str, str]) -> set[tuple[str, str, str, str]]:
    names = sorted(case.keys())
    covered: set[tuple[str, str, str, str]] = set()
    for left_index in range(len(names)):
        for right_index in range(left_index + 1, len(names)):
            left = names[left_index]
            right = names[right_index]
            covered.add((left, case[left], right, case[right]))
    return covered


def generate_pairwise_cases(factors: dict[str, list[str]]) -> list[dict[str, str]]:
    factor_names = sorted(factors.keys())
    full_cases = [
        dict(zip(factor_names, values))
        for values in itertools.product(*(factors[name] for name in factor_names))
    ]

    required_pairs = _all_required_pairs(factors)
    uncovered = set(required_pairs)
    selected: list[dict[str, str]] = []

    while uncovered:
        best_case: dict[str, str] | None = None
        best_cover_count = -1

        for case in full_cases:
            covered = _pairs_covered_by_case(case)
            cover_count = len(uncovered.intersection(covered))
            if cover_count > best_cover_count:
                best_cover_count = cover_count
                best_case = case

        if best_case is None or best_cover_count <= 0:
            raise RuntimeError("failed to cover all pairwise combinations")

        selected.append(best_case)
        uncovered -= _pairs_covered_by_case(best_case)

    selected.sort(key=lambda case: tuple(case[name] for name in factor_names))
    return selected


def coverage_ratio(
    *,
    factors: dict[str, list[str]],
    cases: list[dict[str, str]],
) -> float:
    required = _all_required_pairs(factors)
    covered: set[tuple[str, str, str, str]] = set()
    for case in cases:
        covered |= _pairs_covered_by_case(case)
    if not required:
        return 1.0
    return len(required.intersection(covered)) / len(required)


def _expected_surface(screen: str) -> str:
    mapping = {
        "home": "home",
        "log": "log",
        "coach": "coach",
        "chat": "coach",
        "journey": "journey",
        "onboarding": "onboarding",
        "settings": "settings",
    }
    return mapping.get(screen, "home")


def _decorate_cases(cases: list[dict[str, str]]) -> list[dict[str, str]]:
    decorated: list[dict[str, str]] = []
    for index, case in enumerate(cases, start=1):
        normalized = dict(case)
        normalized["case_id"] = f"ui_matrix_{index:03d}"
        normalized["expected_surface"] = _expected_surface(normalized.get("screen", "home"))
        decorated.append(normalized)
    return decorated


def build_matrix_payload(
    *,
    factors: dict[str, list[str]],
    cases: list[dict[str, str]],
) -> dict[str, Any]:
    decorated_cases = _decorate_cases(cases)
    ratio = coverage_ratio(factors=factors, cases=cases)
    return {
        "matrix_version": "ui_pairwise_matrix_v1",
        "factor_count": len(factors),
        "case_count": len(decorated_cases),
        "pairwise_coverage_ratio": round(ratio, 6),
        "factors": factors,
        "cases": decorated_cases,
    }


def _write_json(path: Path, payload: dict[str, Any]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(
        json.dumps(payload, ensure_ascii=True, indent=2, sort_keys=True) + "\n",
        encoding="utf-8",
    )


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--dimensions",
        required=True,
        help="Path to dimensions json ({factors: {name: [values]}}).",
    )
    parser.add_argument(
        "--out",
        required=True,
        help="Output path for generated matrix json.",
    )
    parser.add_argument(
        "--min-ratio",
        type=float,
        default=1.0,
        help="Minimum acceptable pairwise coverage ratio.",
    )
    parser.add_argument(
        "--check-committed",
        default="",
        help="Optional path to an expected matrix file for drift checks.",
    )
    args = parser.parse_args()

    dimensions = _load_dimensions(Path(args.dimensions))
    raw_cases = generate_pairwise_cases(dimensions)
    payload = build_matrix_payload(factors=dimensions, cases=raw_cases)

    ratio = payload["pairwise_coverage_ratio"]
    if not isinstance(ratio, (int, float)) or ratio < args.min_ratio:
        raise SystemExit(
            f"pairwise coverage below threshold: actual={ratio} min={args.min_ratio}"
        )

    out_path = Path(args.out)
    _write_json(out_path, payload)
    print(
        f"[ui-pairwise] factors={payload['factor_count']} cases={payload['case_count']} ratio={ratio}"
    )

    if args.check_committed:
        committed_path = Path(args.check_committed)
        if not committed_path.exists():
            raise SystemExit(f"committed matrix missing: {committed_path}")
        committed = json.loads(committed_path.read_text(encoding="utf-8"))
        if committed != payload:
            raise SystemExit(
                "generated matrix does not match committed file; "
                "run scripts/generate_ui_pairwise_matrix.py to refresh"
            )

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
