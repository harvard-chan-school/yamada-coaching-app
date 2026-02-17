#!/bin/bash
# scripts/build.sh — Build, test, and analyze the Xcode project.
#
# Usage:
#   ./scripts/build.sh build [--quiet]   Build the app
#   ./scripts/build.sh test              Run all tests
#   ./scripts/build.sh clean             Clean build artifacts
#   ./scripts/build.sh generate          Regenerate Xcode project from project.yml
#   ./scripts/build.sh verify            Generate → Build → Test (Boris loop)

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
PROJECT="$PROJECT_DIR/YamadaCoachApp.xcodeproj"
SCHEME="YamadaCoachApp"
DERIVED_DATA="$PROJECT_DIR/DerivedData"

# Auto-detect best available simulator
detect_destination() {
    # Check for booted simulators first
    local booted
    booted=$(xcrun simctl list devices booted -j 2>/dev/null \
        | python3 -c "
import json, sys
data = json.load(sys.stdin)
for runtime, devices in data.get('devices', {}).items():
    for d in devices:
        if d.get('state') == 'Booted' and 'iPhone' in d.get('name', ''):
            print(d['udid'])
            sys.exit(0)
" 2>/dev/null) || true

    if [ -n "$booted" ]; then
        echo "platform=iOS Simulator,id=$booted"
    else
        echo "platform=iOS Simulator,name=iPhone 16 Pro"
    fi
}

DESTINATION=$(detect_destination)

cmd_generate() {
    echo "Generating Xcode project..."
    cd "$PROJECT_DIR" && xcodegen generate
    echo "Done."
}

cmd_build() {
    local quiet="${1:-}"
    echo "Building $SCHEME..."

    local extra_flags=""
    if [ "$quiet" = "--quiet" ]; then
        extra_flags="-quiet"
    fi

    xcodebuild build \
        -project "$PROJECT" \
        -scheme "$SCHEME" \
        -destination "$DESTINATION" \
        -derivedDataPath "$DERIVED_DATA" \
        CODE_SIGNING_ALLOWED=NO \
        $extra_flags \
        2>&1 | {
            if [ "$quiet" = "--quiet" ]; then
                # Only show errors
                grep -E "(error:|BUILD FAILED|BUILD SUCCEEDED)" || true
            else
                # Use xcpretty if available, otherwise raw output
                if command -v xcpretty &>/dev/null; then
                    xcpretty
                else
                    cat
                fi
            fi
        }

    echo "Build complete."
}

cmd_test() {
    echo "Running tests for $SCHEME..."

    xcodebuild test \
        -project "$PROJECT" \
        -scheme "$SCHEME" \
        -destination "$DESTINATION" \
        -derivedDataPath "$DERIVED_DATA" \
        CODE_SIGNING_ALLOWED=NO \
        2>&1 | {
            if command -v xcpretty &>/dev/null; then
                xcpretty --test
            else
                cat
            fi
        }

    echo "Tests complete."
}

cmd_clean() {
    echo "Cleaning..."
    xcodebuild clean \
        -project "$PROJECT" \
        -scheme "$SCHEME" \
        2>/dev/null || true
    rm -rf "$DERIVED_DATA"
    echo "Clean complete."
}

cmd_verify() {
    echo "=== Boris Verification Loop ==="
    echo ""

    echo "[1/3] Generating project..."
    cmd_generate

    echo ""
    echo "[2/3] Building..."
    cmd_build

    echo ""
    echo "[3/3] Running tests..."
    cmd_test

    echo ""
    echo "=== All checks passed ==="
}

case "${1:-help}" in
    build)    cmd_build "${2:-}" ;;
    test)     cmd_test ;;
    clean)    cmd_clean ;;
    generate) cmd_generate ;;
    verify)   cmd_verify ;;
    help|*)
        echo "Usage: build.sh <command>"
        echo ""
        echo "Commands:"
        echo "  build [--quiet]  Build the app"
        echo "  test             Run all tests"
        echo "  clean            Clean build artifacts"
        echo "  generate         Regenerate Xcode project"
        echo "  verify           Full Boris loop (generate → build → test)"
        ;;
esac
