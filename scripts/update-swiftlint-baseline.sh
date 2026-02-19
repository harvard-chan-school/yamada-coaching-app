#!/usr/bin/env bash
#
# scripts/update-swiftlint-baseline.sh - Refresh SwiftLint baseline.
#
# This command intentionally snapshots current SwiftLint debt so `make lint`
# can fail only for newly introduced issues.

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PROJECT_DIR"

BASE_CONFIG=".swiftlint.base.yml"
BASELINE_FILE=".swiftlint-baseline.json"

if [ "$#" -gt 0 ]; then
    TARGET_PATHS=("$@")
else
    TARGET_PATHS=("YamadaCoachApp/" "Tests/" "Widgets/")
fi

if ! command -v swiftlint >/dev/null 2>&1; then
    echo "error: swiftlint is not installed." >&2
    echo "hint: run 'make bootstrap-tools' and retry." >&2
    exit 1
fi

if [ ! -f "$BASE_CONFIG" ]; then
    echo "error: base config '$BASE_CONFIG' not found." >&2
    exit 1
fi

TEMP_BASELINE="$(mktemp "${PROJECT_DIR}/.swiftlint-baseline.tmp.XXXXXX.json")"
trap 'rm -f "$TEMP_BASELINE"' EXIT

echo "Generating baseline using config: $BASE_CONFIG"
set +e
swiftlint lint \
    --strict \
    --force-exclude \
    --config "$BASE_CONFIG" \
    --write-baseline "$TEMP_BASELINE" \
    "${TARGET_PATHS[@]}"
LINT_EXIT_CODE=$?
set -e

if [ ! -s "$TEMP_BASELINE" ]; then
    echo "error: baseline generation failed; no baseline output was produced." >&2
    exit 1
fi

mv "$TEMP_BASELINE" "$BASELINE_FILE"
trap - EXIT

echo "Baseline updated: $BASELINE_FILE"
echo "SwiftLint exit code during baseline generation: $LINT_EXIT_CODE"
swiftlint baseline report "$BASELINE_FILE" --reporter summary
