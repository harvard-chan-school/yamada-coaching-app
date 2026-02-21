#!/bin/bash
# scripts/sim.sh — Simulator management for Claude Code UI verification.
#
# Usage:
#   ./scripts/sim.sh status             Show booted simulators
#   ./scripts/sim.sh boot [device]      Boot simulator (default: iPhone 16 Pro)
#   ./scripts/sim.sh shutdown           Shutdown all booted simulators
#   ./scripts/sim.sh screenshot [path]  Capture screenshot (default: /tmp/yamada_screenshot.png)
#   ./scripts/sim.sh install [app]      Install .app on booted simulator
#   ./scripts/sim.sh launch [args...]   Launch app (with optional launch arguments)
#   ./scripts/sim.sh terminate          Terminate the app
#   ./scripts/sim.sh openurl <url>      Open a deep link URL
#   ./scripts/sim.sh full-cycle [screen] Build→Install→Launch→Screenshot (with optional screen)

set -euo pipefail

BUNDLE_ID="com.yamadacoach.app"
PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
DERIVED_DATA="$PROJECT_DIR/DerivedData"
SCREENSHOT_DIR="/tmp/yamada_ui"
DEFAULT_SCREENSHOT="$SCREENSHOT_DIR/screenshot.png"

# Find the first booted simulator UDID
get_booted_udid() {
    local udid
    udid=$(xcrun simctl list devices booted -j \
        | python3 -c "
import json, sys
data = json.load(sys.stdin)
for runtime, devices in data.get('devices', {}).items():
    for d in devices:
        if d.get('state') == 'Booted':
            print(d['udid'])
            sys.exit(0)
sys.exit(1)
" 2>/dev/null) || true
    echo "$udid"
}

# Find the built .app bundle
find_app_bundle() {
    local app_path
    app_path=$(find "$DERIVED_DATA" -name "YamadaCoachApp.app" -path "*/Build/Products/Debug-iphonesimulator/*" 2>/dev/null | head -1)
    echo "$app_path"
}

cmd_status() {
    echo "=== Booted Simulators ==="
    xcrun simctl list devices booted
    local udid
    udid=$(get_booted_udid)
    if [ -n "$udid" ]; then
        echo ""
        echo "Active UDID: $udid"
        echo "App installed: $(xcrun simctl listapps "$udid" 2>/dev/null | grep -c "$BUNDLE_ID" || echo "unknown")"
    else
        echo ""
        echo "No booted simulators found."
    fi
}

cmd_boot() {
    local device="${1:-iPhone 16 Pro}"
    echo "Booting simulator: $device"
    xcrun simctl boot "$device" 2>/dev/null || echo "Already booted or device not found"
    # Open Simulator.app to show the UI
    open -a Simulator
    echo "Waiting for boot..."
    sleep 3
    cmd_status
}

cmd_shutdown() {
    echo "Shutting down all simulators..."
    xcrun simctl shutdown all
    echo "Done."
}

cmd_screenshot() {
    local output_path="${1:-$DEFAULT_SCREENSHOT}"
    local udid
    udid=$(get_booted_udid)
    if [ -z "$udid" ]; then
        echo "ERROR: No booted simulator found. Run: ./scripts/sim.sh boot" >&2
        exit 1
    fi

    mkdir -p "$(dirname "$output_path")"
    xcrun simctl io "$udid" screenshot "$output_path" 2>/dev/null
    echo "$output_path"
}

cmd_install() {
    local app_path="${1:-}"
    if [ -z "$app_path" ]; then
        app_path=$(find_app_bundle)
    fi
    if [ -z "$app_path" ] || [ ! -d "$app_path" ]; then
        echo "ERROR: No .app bundle found. Build first: ./scripts/build.sh build" >&2
        exit 1
    fi

    local udid
    udid=$(get_booted_udid)
    if [ -z "$udid" ]; then
        echo "ERROR: No booted simulator found." >&2
        exit 1
    fi

    echo "Installing $app_path on $udid..."
    xcrun simctl install "$udid" "$app_path"
    echo "Installed."
}

cmd_launch() {
    local udid
    udid=$(get_booted_udid)
    if [ -z "$udid" ]; then
        echo "ERROR: No booted simulator found." >&2
        exit 1
    fi

    # Terminate existing instance
    xcrun simctl terminate "$udid" "$BUNDLE_ID" 2>/dev/null || true
    sleep 0.5

    echo "Launching $BUNDLE_ID..."
    xcrun simctl launch "$udid" "$BUNDLE_ID" "$@"
    echo "Launched."
}

cmd_terminate() {
    local udid
    udid=$(get_booted_udid)
    if [ -z "$udid" ]; then
        echo "No booted simulator." >&2
        exit 1
    fi
    xcrun simctl terminate "$udid" "$BUNDLE_ID" 2>/dev/null || echo "App not running."
    echo "Terminated."
}

cmd_openurl() {
    local url="${1:?Usage: sim.sh openurl <url>}"
    local udid
    udid=$(get_booted_udid)
    if [ -z "$udid" ]; then
        echo "ERROR: No booted simulator found." >&2
        exit 1
    fi
    xcrun simctl openurl "$udid" "$url"
    echo "Opened: $url"
}

cmd_full_cycle() {
    local screen="${1:-home}"
    echo "=== Full Cycle: Build → Install → Launch → Screenshot ==="
    echo ""

    # Build
    echo "[1/4] Building..."
    "$PROJECT_DIR/scripts/build.sh" build --quiet

    # Install
    echo "[2/4] Installing..."
    cmd_install

    # Launch with deterministic UI-testing auth bypass so full-cycle reaches target screen.
    echo "[3/4] Launching (screen=$screen, mock-data, ui-testing)..."
    cmd_launch --ui-testing --mock-data --screen "$screen"
    sleep 3

    # Screenshot
    echo "[4/4] Taking screenshot..."
    local ts
    ts=$(date +%Y%m%d_%H%M%S)
    local path="$SCREENSHOT_DIR/${screen}_${ts}.png"
    cmd_screenshot "$path"

    echo ""
    echo "=== Done ==="
    echo "Screenshot: $path"
}

# Main dispatch
case "${1:-help}" in
    status)     cmd_status ;;
    boot)       cmd_boot "${2:-}" ;;
    shutdown)   cmd_shutdown ;;
    screenshot) cmd_screenshot "${2:-}" ;;
    install)    cmd_install "${2:-}" ;;
    launch)     shift; cmd_launch "$@" ;;
    terminate)  cmd_terminate ;;
    openurl)    cmd_openurl "${2:-}" ;;
    full-cycle) cmd_full_cycle "${2:-home}" ;;
    help|*)
        echo "Usage: sim.sh <command> [args]"
        echo ""
        echo "Commands:"
        echo "  status             Show booted simulators"
        echo "  boot [device]      Boot a simulator (default: iPhone 16 Pro)"
        echo "  shutdown           Shutdown all simulators"
        echo "  screenshot [path]  Take screenshot (default: $DEFAULT_SCREENSHOT)"
        echo "  install [app]      Install .app bundle on simulator"
        echo "  launch [args]      Launch app with optional args (--mock-data, --screen X)"
        echo "  terminate          Terminate the app"
        echo "  openurl <url>      Open deep link (yamadacoach://home)"
        echo "  full-cycle [screen] Build→Install→Launch→Screenshot"
        ;;
esac
