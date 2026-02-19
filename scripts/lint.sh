#!/usr/bin/env bash
#
# scripts/lint.sh - Stable lint entrypoint for local/CI environments.
#
# Primary lint engine is swift-format from the active Xcode toolchain to avoid
# parser/toolchain skew (e.g. PATH pointing to older swift-format binaries).
# SwiftLint is treated as optional enhancement and runs when installed.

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

"$SWIFT_FORMAT_BIN" lint --configuration .swift-format --recursive "${TARGET_PATHS[@]}"

if command -v swiftlint >/dev/null 2>&1; then
    echo "Using swiftlint: $(command -v swiftlint)"
    SWIFTLINT_CONFIG=".swiftlint.yml"
    if [ -f "$SWIFTLINT_CONFIG" ]; then
        swiftlint lint --strict --force-exclude --config "$SWIFTLINT_CONFIG" "${TARGET_PATHS[@]}"
    else
        swiftlint lint --strict "${TARGET_PATHS[@]}"
    fi
else
    REQUIRE_SWIFTLINT="${REQUIRE_SWIFTLINT:-0}"
    if [ "${CI:-}" = "true" ]; then
        REQUIRE_SWIFTLINT=1
    fi

    if [ "$REQUIRE_SWIFTLINT" = "1" ]; then
        echo "error: swiftlint is required in this environment but not installed." >&2
        echo "hint: run 'make bootstrap-tools' to install swiftlint via Homebrew." >&2
        exit 1
    fi

    echo "note: swiftlint is not installed; skipped SwiftLint checks."
    echo "note: install optional tooling with 'make bootstrap-tools'."
fi

echo "Lint complete."
