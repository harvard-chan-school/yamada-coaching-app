#!/usr/bin/env bash

set -euo pipefail

APP_DIR="$(cd "$(dirname "$0")/.." && pwd)"
BACKEND_DIR="${YAMADA_BACKEND_DIR:-/Users/odasoya/yamada_coaching_backend}"
SOURCE_PATH="${OPENAPI_CONTRACT_SOURCE_PATH:-$BACKEND_DIR/schemas/openapi_contract_baseline.json}"
TARGET_DIR="$APP_DIR/md_files/contracts"
TARGET_PATH="$TARGET_DIR/openapi_contract_baseline.json"

if [ ! -f "$SOURCE_PATH" ]; then
  echo "error: source contract snapshot not found: $SOURCE_PATH" >&2
  echo "hint: run backend scripts/export_openapi_contract_baseline.py first." >&2
  exit 1
fi

mkdir -p "$TARGET_DIR"
cp "$SOURCE_PATH" "$TARGET_PATH"

"$APP_DIR/scripts/generate_api_operation_catalog.py" \
  --snapshot "$TARGET_PATH" \
  --out "$APP_DIR/YamadaCoachApp/Core/Networking/Generated/APIOperationCatalog.generated.swift"

if command -v shasum >/dev/null 2>&1; then
  CONTRACT_SHA="$(shasum -a 256 "$TARGET_PATH" | awk '{print $1}')"
  echo "$CONTRACT_SHA  $TARGET_PATH"
fi

echo "[openapi-sync] synchronized contract snapshot into app repo"
