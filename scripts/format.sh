#!/usr/bin/env bash
#
# scripts/format.sh - Stable formatter entrypoint.
#
# Always uses Xcode toolchain swift-format via xcrun to avoid syntax/parser
# mismatches from PATH-installed swift-format binaries.

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PROJECT_DIR"

if [ "$#" -gt 0 ]; then
    TARGET_PATHS=("$@")
else
    TARGET_PATHS=("YamadaCoachApp/" "Tests/" "Widgets/")
fi

SWIFT_FORMAT_BIN="$(xcrun --find swift-format 2>/dev/null || true)"
if [ -z "$SWIFT_FORMAT_BIN" ]; then
    echo "error: swift-format not found in active Xcode toolchain." >&2
    echo "hint: run 'xcode-select -s /Applications/Xcode.app' and retry." >&2
    exit 1
fi

echo "Using swift-format: $SWIFT_FORMAT_BIN ($("$SWIFT_FORMAT_BIN" --version))"
echo "Using toolchain: $(xcrun swift --version | head -n 1)"

"$SWIFT_FORMAT_BIN" format --configuration .swift-format --in-place --recursive "${TARGET_PATHS[@]}"

echo "Format complete."
