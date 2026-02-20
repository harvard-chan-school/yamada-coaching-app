#!/bin/bash
# scripts/build.sh — Build, test, and analyze the Xcode project.
#
# Usage:
#   ./scripts/build.sh build [--quiet]   Build the app
#   ./scripts/build.sh build --device     Build for real iOS device (codesign enabled)
#   ./scripts/build.sh build --destination "platform=iOS,id=<UDID>"
#   ./scripts/build.sh test              Run all tests
#   ./scripts/build.sh clean             Clean build artifacts
#   ./scripts/build.sh generate          Regenerate Xcode project from project.yml
#   ./scripts/build.sh verify            Generate → Build → Test (Boris loop)

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
PROJECT="$PROJECT_DIR/YamadaCoachApp.xcodeproj"
SCHEME="YamadaCoachApp"
DERIVED_DATA="$PROJECT_DIR/DerivedData"

# Auto-detect best available simulator.
# Prefer a booted iPhone simulator, else choose the newest available iPhone runtime/device.
detect_destination() {
    # Check for booted simulators first
    local booted
    booted="$(
        xcrun simctl list devices booted -j 2>/dev/null \
            | python3 -c "
import json, sys
data = json.load(sys.stdin)
for devices in data.get('devices', {}).values():
    for device in devices:
        if device.get('state') == 'Booted' and 'iPhone' in device.get('name', ''):
            print(device.get('udid', ''))
            sys.exit(0)
" 2>/dev/null || true
    )"

    if [ -n "$booted" ]; then
        echo "platform=iOS Simulator,id=$booted"
        return
    fi

    local available
    available="$(
        xcrun simctl list devices available -j 2>/dev/null \
            | python3 -c "
import json
import re
import sys

payload = json.load(sys.stdin)
candidates = []
for runtime, devices in payload.get('devices', {}).items():
    if 'iOS' not in runtime:
        continue
    match = re.search(r'iOS[- ](\\d+)(?:[-.](\\d+))?(?:[-.](\\d+))?', runtime, re.IGNORECASE)
    if match:
        version = tuple(int(group or 0) for group in match.groups())
    else:
        version = (0, 0, 0)
    for device in devices:
        name = device.get('name', '')
        if 'iPhone' not in name:
            continue
        if device.get('isAvailable') is False:
            continue
        availability = str(device.get('availability', ''))
        if 'unavailable' in availability.lower():
            continue
        udid = device.get('udid', '')
        if udid:
            candidates.append((version, name, udid))

if candidates:
    candidates.sort(key=lambda item: (item[0], item[1]), reverse=True)
    print(candidates[0][2])
" 2>/dev/null || true
    )"

    if [ -n "$available" ]; then
        echo "platform=iOS Simulator,id=$available"
        return
    fi

    # Last resort fallback.
    echo "platform=iOS Simulator,name=iPhone Air"
}

DESTINATION=$(detect_destination)

cmd_generate() {
    echo "Generating Xcode project..."
    cd "$PROJECT_DIR" && xcodegen generate
    echo "Done."
}

cmd_build() {
    local quiet=""
    local destination="$DESTINATION"
    local code_signing_allowed="NO"

    while [ $# -gt 0 ]; do
        case "$1" in
            --quiet)
                quiet="--quiet"
                ;;
            --device)
                destination="generic/platform=iOS"
                code_signing_allowed="YES"
                ;;
            --allow-signing)
                code_signing_allowed="YES"
                ;;
            --destination)
                shift
                destination="${1:-$destination}"
                ;;
            --destination=*)
                destination="${1#*=}"
                ;;
        esac
        shift
    done

    echo "Building $SCHEME..."

    local extra_flags=""
    if [ "$quiet" = "--quiet" ]; then
        extra_flags="-quiet"
    fi

    xcodebuild build \
        -project "$PROJECT" \
        -scheme "$SCHEME" \
        -destination "$destination" \
        -derivedDataPath "$DERIVED_DATA" \
        CODE_SIGNING_ALLOWED="$code_signing_allowed" \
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
    local destination="${XCODE_TEST_DESTINATION:-$DESTINATION}"
    local code_signing_allowed="NO"
    local -a only_testing=()

    while [ $# -gt 0 ]; do
        case "$1" in
            --device)
                destination="generic/platform=iOS"
                code_signing_allowed="YES"
                ;;
            --allow-signing)
                code_signing_allowed="YES"
                ;;
            --destination)
                shift
                destination="${1:-$destination}"
                ;;
            --destination=*)
                destination="${1#*=}"
                ;;
            --only-testing)
                shift
                if [ -n "${1:-}" ]; then
                    only_testing+=("-only-testing:$1")
                fi
                ;;
            --only-testing=*)
                only_testing+=("-only-testing:${1#*=}")
                ;;
        esac
        shift
    done

    echo "Running tests for $SCHEME..."

    if [ "${#only_testing[@]}" -gt 0 ]; then
        xcodebuild test \
            -project "$PROJECT" \
            -scheme "$SCHEME" \
            -destination "$destination" \
            -derivedDataPath "$DERIVED_DATA" \
            "${only_testing[@]}" \
            CODE_SIGNING_ALLOWED="$code_signing_allowed" \
            2>&1 | {
                if command -v xcpretty &>/dev/null; then
                    xcpretty --test
                else
                    cat
                fi
            }
    else
        xcodebuild test \
            -project "$PROJECT" \
            -scheme "$SCHEME" \
            -destination "$destination" \
            -derivedDataPath "$DERIVED_DATA" \
            CODE_SIGNING_ALLOWED="$code_signing_allowed" \
            2>&1 | {
                if command -v xcpretty &>/dev/null; then
                    xcpretty --test
                else
                    cat
                fi
            }
    fi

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
    build)    shift; cmd_build "$@" ;;
    test)     shift; cmd_test "$@" ;;
    clean)    cmd_clean ;;
    generate) cmd_generate ;;
    verify)   cmd_verify ;;
    help|*)
        echo "Usage: build.sh <command>"
        echo ""
        echo "Commands:"
        echo "  build [--quiet] [--device] [--destination <dest>]  Build the app"
        echo "  test [--device] [--destination <dest>] [--only-testing <Target/TestCase>]  Run tests"
        echo "  clean            Clean build artifacts"
        echo "  generate         Regenerate Xcode project"
        echo "  verify           Full Boris loop (generate → build → test)"
        ;;
esac
