#!/usr/bin/env bash
set -euo pipefail

APP_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BACKEND_ROOT="${YAMADA_BACKEND_DIR:-/Users/odasoya/yamada_coaching_backend}"

APP_REPO="${APP_REPO:-harvard-chan-school/yamada-coaching-app}"
BACKEND_REPO="${BACKEND_REPO:-harvard-chan-school/yamada_coaching_backend}"
APP_BRANCH="${APP_BRANCH:-main}"
BACKEND_BRANCH="${BACKEND_BRANCH:-main}"

"$APP_ROOT/scripts/configure_required_checks.sh" "$APP_REPO" "$APP_BRANCH"
"$APP_ROOT/scripts/configure_merge_queue_ruleset.sh" "$APP_REPO" "$APP_BRANCH"

if [[ ! -x "$BACKEND_ROOT/scripts/configure_required_checks.sh" ]]; then
  echo "[required-checks] backend script not found: $BACKEND_ROOT/scripts/configure_required_checks.sh" >&2
  exit 1
fi

"$BACKEND_ROOT/scripts/configure_required_checks.sh" "$BACKEND_REPO" "$BACKEND_BRANCH"
"$BACKEND_ROOT/scripts/configure_merge_queue_ruleset.sh" "$BACKEND_REPO" "$BACKEND_BRANCH"
