#!/usr/bin/env bash
#
# scripts/ui-matrix-verify.sh
# Deterministic pairwise UI matrix verification using a single XCUITest entrypoint.
#
# Environment variables:
#   - UI_MATRIX_PROJECT (default: YamadaCoachApp.xcodeproj)
#   - UI_MATRIX_SCHEME (default: YamadaCoachApp)
#   - UI_MATRIX_DERIVED_DATA (default: ./DerivedData)
#   - UI_MATRIX_DESTINATION (default: auto-detected simulator)
#   - UI_MATRIX_FILE (default: Tests/matrix/ui_state_matrix.json)
#   - UI_MATRIX_SEED (default: 20260220)
#   - UI_MATRIX_MAX_CASES (default: 12, 0 = all cases)
#   - UI_MATRIX_ARTIFACT_DIR (default: .agentic_artifacts/ui_matrix_<timestamp>)
#   - UI_MATRIX_TEST_IDENTIFIER (default: YamadaCoachAppUITests/YamadaCoachAppUITests/testMatrixScenarioLaunchesExpectedSurface)
#   - UI_MATRIX_ENFORCE_NO_SKIPS (default: 1)
#

set -euo pipefail

APP_DIR="$(cd "$(dirname "$0")/.." && pwd)"
PROJECT="${UI_MATRIX_PROJECT:-${APP_DIR}/YamadaCoachApp.xcodeproj}"
SCHEME="${UI_MATRIX_SCHEME:-YamadaCoachApp}"
DERIVED_DATA="${UI_MATRIX_DERIVED_DATA:-${APP_DIR}/DerivedData}"
DESTINATION="${UI_MATRIX_DESTINATION:-}"
MATRIX_FILE="${UI_MATRIX_FILE:-${APP_DIR}/Tests/matrix/ui_state_matrix.json}"
UI_MATRIX_SEED="${UI_MATRIX_SEED:-20260220}"
UI_MATRIX_MAX_CASES="${UI_MATRIX_MAX_CASES:-12}"
UI_MATRIX_ARTIFACT_DIR="${UI_MATRIX_ARTIFACT_DIR:-${APP_DIR}/.agentic_artifacts/ui_matrix_$(date +%Y%m%d_%H%M%S)}"
UI_MATRIX_TEST_IDENTIFIER="${UI_MATRIX_TEST_IDENTIFIER:-YamadaCoachAppUITests/YamadaCoachAppUITests/testMatrixScenarioLaunchesExpectedSurface}"
UI_MATRIX_ENFORCE_NO_SKIPS="${UI_MATRIX_ENFORCE_NO_SKIPS:-1}"

if ! command -v xcodebuild >/dev/null 2>&1; then
  echo "error: xcodebuild is required." >&2
  exit 1
fi
if ! command -v xcrun >/dev/null 2>&1; then
  echo "error: xcrun is required." >&2
  exit 1
fi
if ! command -v jq >/dev/null 2>&1; then
  echo "error: jq is required." >&2
  exit 1
fi
if ! command -v python3 >/dev/null 2>&1; then
  echo "error: python3 is required." >&2
  exit 1
fi

if [ ! -f "$MATRIX_FILE" ]; then
  echo "error: matrix file not found: $MATRIX_FILE" >&2
  exit 1
fi

if ! [[ "$UI_MATRIX_MAX_CASES" =~ ^[0-9]+$ ]]; then
  echo "error: UI_MATRIX_MAX_CASES must be an integer >= 0." >&2
  exit 1
fi

if ! [[ "$UI_MATRIX_ENFORCE_NO_SKIPS" =~ ^[01]$ ]]; then
  echo "error: UI_MATRIX_ENFORCE_NO_SKIPS must be 0 or 1." >&2
  exit 1
fi

detect_destination() {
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

  echo "platform=iOS Simulator,name=iPhone Air"
}

if [ -z "$DESTINATION" ]; then
  DESTINATION="$(detect_destination)"
fi

mkdir -p "$UI_MATRIX_ARTIFACT_DIR"
mkdir -p "$UI_MATRIX_ARTIFACT_DIR/xcresult"

SELECTED_CASES_FILE="$UI_MATRIX_ARTIFACT_DIR/selected_cases.json"
CASE_RUN_LIST_FILE="$UI_MATRIX_ARTIFACT_DIR/case_run_list.tsv"
CASE_SUMMARY_TSV="$UI_MATRIX_ARTIFACT_DIR/case_summaries.tsv"
REPORT_PATH="$UI_MATRIX_ARTIFACT_DIR/ui_matrix_report.json"
REPRO_PATH="$UI_MATRIX_ARTIFACT_DIR/repro-command.sh"

python3 - "$MATRIX_FILE" "$UI_MATRIX_SEED" "$UI_MATRIX_MAX_CASES" "$SELECTED_CASES_FILE" "$CASE_RUN_LIST_FILE" <<'PY'
import json
import random
import sys
from pathlib import Path

matrix_path = Path(sys.argv[1])
seed = sys.argv[2]
max_cases = int(sys.argv[3])
selected_out = Path(sys.argv[4])
run_list_out = Path(sys.argv[5])

payload = json.loads(matrix_path.read_text(encoding="utf-8"))
cases = payload.get("cases")
if not isinstance(cases, list) or not cases:
    raise SystemExit("matrix payload must contain non-empty cases")

rng = random.Random(seed)
ordered = list(cases)
rng.shuffle(ordered)
if max_cases > 0:
    ordered = ordered[:max_cases]

for index, case in enumerate(ordered, start=1):
    case.setdefault("case_id", f"ui_matrix_selected_{index:03d}")

selected_out.write_text(
    json.dumps(ordered, ensure_ascii=True, indent=2, sort_keys=True) + "\n",
    encoding="utf-8",
)

lines: list[str] = []
for case in ordered:
    case_id = case["case_id"]
    compact = json.dumps(case, ensure_ascii=True, separators=(",", ":"))
    lines.append(f"{case_id}\t{compact}")
run_list_out.write_text("\n".join(lines) + "\n", encoding="utf-8")
PY

cat >"$REPRO_PATH" <<EOF
#!/usr/bin/env bash
cd "$APP_DIR"
UI_MATRIX_SEED="$UI_MATRIX_SEED" \
UI_MATRIX_MAX_CASES="$UI_MATRIX_MAX_CASES" \
UI_MATRIX_FILE="$MATRIX_FILE" \
UI_MATRIX_TEST_IDENTIFIER="$UI_MATRIX_TEST_IDENTIFIER" \
./scripts/ui-matrix-verify.sh
EOF
chmod +x "$REPRO_PATH"

echo "UI matrix destination: $DESTINATION"
echo "UI matrix seed: $UI_MATRIX_SEED"
echo "UI matrix artifact dir: $UI_MATRIX_ARTIFACT_DIR"

echo "Building for testing..."
xcodebuild build-for-testing \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -destination "$DESTINATION" \
  -derivedDataPath "$DERIVED_DATA" \
  CODE_SIGNING_ALLOWED=NO \
  2>&1 | {
    if command -v xcpretty >/dev/null 2>&1; then
      xcpretty
    else
      cat
    fi
  }

XCTESTRUN_PATH="$(
  find "$DERIVED_DATA/Build/Products" -name "*.xctestrun" -print -quit
)"
if [ -z "$XCTESTRUN_PATH" ]; then
  echo "error: .xctestrun file not found under $DERIVED_DATA/Build/Products" >&2
  exit 1
fi

xcresult_summary_json() {
  local bundle_path="$1"
  if xcrun xcresulttool get test-results summary --path "$bundle_path" --format json >/dev/null 2>&1; then
    xcrun xcresulttool get test-results summary --path "$bundle_path" --format json
  else
    xcrun xcresulttool get test-results summary --path "$bundle_path"
  fi
}

assert_case_quality() {
  local bundle_path="$1"
  local case_id="$2"
  local summary_json
  summary_json="$(xcresult_summary_json "$bundle_path")"

  local passed failed skipped result
  passed="$(jq -r '.passedTests // 0' <<<"$summary_json")"
  failed="$(jq -r '.failedTests // 0' <<<"$summary_json")"
  skipped="$(jq -r '.skippedTests // 0' <<<"$summary_json")"
  result="$(jq -r '.result // "unknown"' <<<"$summary_json")"

  echo "${case_id}: result=${result}, passed=${passed}, failed=${failed}, skipped=${skipped}"
  printf '%s\t%s\t%s\t%s\t%s\n' "$case_id" "$result" "$passed" "$failed" "$skipped" >>"$CASE_SUMMARY_TSV"

  if [ "$failed" -gt 0 ]; then
    echo "error: ui matrix case failed: $case_id" >&2
    exit 1
  fi

  if [ "$passed" -le 0 ]; then
    echo "error: ui matrix case produced zero passing tests: $case_id" >&2
    exit 1
  fi

  if [ "$UI_MATRIX_ENFORCE_NO_SKIPS" -eq 1 ] && [ "$skipped" -gt 0 ]; then
    echo "error: ui matrix case produced skipped tests: $case_id" >&2
    exit 1
  fi
}

rm -f "$CASE_SUMMARY_TSV"
touch "$CASE_SUMMARY_TSV"

while IFS=$'\t' read -r case_id case_json; do
  [ -n "${case_id:-}" ] || continue
  [ -n "${case_json:-}" ] || continue

  echo "Running UI matrix case: $case_id"
  export YAMADA_UI_TEST_MATRIX_CASE_JSON="$case_json"
  export SIMCTL_CHILD_YAMADA_UI_TEST_MATRIX_CASE_JSON="$case_json"

  RESULT_BUNDLE="$UI_MATRIX_ARTIFACT_DIR/xcresult/${case_id}.xcresult"
  rm -rf "$RESULT_BUNDLE"

  xcodebuild test-without-building \
    -xctestrun "$XCTESTRUN_PATH" \
    -destination "$DESTINATION" \
    -resultBundlePath "$RESULT_BUNDLE" \
    -only-testing:"$UI_MATRIX_TEST_IDENTIFIER" \
    CODE_SIGNING_ALLOWED=NO \
    2>&1 | {
      if command -v xcpretty >/dev/null 2>&1; then
        xcpretty --test
      else
        cat
      fi
    }

  assert_case_quality "$RESULT_BUNDLE" "$case_id"
done <"$CASE_RUN_LIST_FILE"

unset YAMADA_UI_TEST_MATRIX_CASE_JSON
unset SIMCTL_CHILD_YAMADA_UI_TEST_MATRIX_CASE_JSON

python3 - "$SELECTED_CASES_FILE" "$CASE_SUMMARY_TSV" "$REPORT_PATH" "$UI_MATRIX_SEED" "$UI_MATRIX_MAX_CASES" <<'PY'
import json
import sys
from datetime import datetime, timezone
from pathlib import Path

selected_cases_path = Path(sys.argv[1])
summary_tsv_path = Path(sys.argv[2])
report_path = Path(sys.argv[3])
seed = sys.argv[4]
max_cases = int(sys.argv[5])

selected_cases = json.loads(selected_cases_path.read_text(encoding="utf-8"))
summaries = []
for line in summary_tsv_path.read_text(encoding="utf-8").splitlines():
    if not line.strip():
        continue
    case_id, result, passed, failed, skipped = line.split("\t")
    summaries.append(
        {
            "case_id": case_id,
            "result": result,
            "passed": int(passed),
            "failed": int(failed),
            "skipped": int(skipped),
        }
    )

payload = {
    "schema_version": "ui_matrix_report_v1",
    "generated_at": datetime.now(timezone.utc).isoformat(),
    "seed": seed,
    "max_cases": max_cases,
    "selected_case_count": len(selected_cases),
    "summary_count": len(summaries),
    "cases": summaries,
}
report_path.write_text(
    json.dumps(payload, ensure_ascii=True, indent=2, sort_keys=True) + "\n",
    encoding="utf-8",
)
PY

echo "UI matrix verification completed successfully."
echo "Report: $REPORT_PATH"
