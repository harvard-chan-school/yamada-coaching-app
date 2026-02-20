#!/usr/bin/env bash
#
# scripts/bootstrap-tools.sh - Provision optional local dev tools.
#
# Required:
# - Xcode toolchain swift-format (validated via xcrun)
# Optional:
# - SwiftLint (installed via Homebrew when available)
# - ShellCheck (installed via Homebrew when available)

set -euo pipefail

if ! xcode-select -p >/dev/null 2>&1; then
    echo "error: Xcode command line tools are not configured." >&2
    echo "hint: run 'xcode-select -s /Applications/Xcode.app' and retry." >&2
    exit 1
fi

if ! xcrun --find swift-format >/dev/null 2>&1; then
    echo "error: swift-format is unavailable in the active Xcode toolchain." >&2
    exit 1
fi

echo "Xcode swift-format: $(xcrun --find swift-format)"
echo "Xcode swift-format version: $(xcrun swift-format --version)"
echo "Xcode swift version: $(xcrun swift --version | head -n 1)"

if command -v brew >/dev/null 2>&1; then
    if command -v swiftlint >/dev/null 2>&1; then
        echo "SwiftLint already installed: $(command -v swiftlint)"
    else
        echo "Installing SwiftLint via Homebrew..."
        if brew list swiftlint >/dev/null 2>&1; then
            brew upgrade swiftlint || true
        else
            brew install swiftlint
        fi
    fi

    if command -v shellcheck >/dev/null 2>&1; then
        echo "ShellCheck already installed: $(command -v shellcheck)"
    else
        echo "Installing ShellCheck via Homebrew..."
        if brew list shellcheck >/dev/null 2>&1; then
            brew upgrade shellcheck || true
        else
            brew install shellcheck
        fi
    fi

    echo "SwiftLint: $(command -v swiftlint || echo 'not found')"
    swiftlint version || true
    echo "ShellCheck: $(command -v shellcheck || echo 'not found')"
    shellcheck --version | head -n 2 || true
    echo "hint: refresh baseline after rule changes with 'make lint-baseline'."
    exit 0
fi

echo "note: Homebrew not found; optional tooling installation skipped."
echo "note: install SwiftLint and ShellCheck manually to enable full lint rules."
