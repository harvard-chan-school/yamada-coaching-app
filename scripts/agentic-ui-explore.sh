#!/usr/bin/env bash
#
# scripts/agentic-ui-explore.sh
# Simulator-based agentic UI exploration runner (Phase 2).
#
# Environment variables:
#   - AGENTIC_EXPLORE_SCENARIOS (default: Tests/matrix/agentic_ui_scenarios_v1.json)
#   - AGENTIC_EXPLORE_SEED (default: 20260220)
#   - AGENTIC_EXPLORE_BUDGET (default: 8, 0 = all)
#   - AGENTIC_EXPLORE_BUILD (default: 1)
#   - AGENTIC_EXPLORE_INSTALL (default: 1)
#   - AGENTIC_EXPLORE_FAIL_ON_CRITICAL (default: 1)
#   - AGENTIC_EXPLORE_ARTIFACT_DIR (default: .agentic_artifacts/agentic_explore_<timestamp>)
#   - AGENTIC_BUNDLE_ID (default: com.yamadacoach.app)
#

set -euo pipefail

APP_DIR="$(cd "$(dirname "$0")/.." && pwd)"
AGENTIC_EXPLORE_SCENARIOS="${AGENTIC_EXPLORE_SCENARIOS:-${APP_DIR}/Tests/matrix/agentic_ui_scenarios_v1.json}"
AGENTIC_EXPLORE_SEED="${AGENTIC_EXPLORE_SEED:-20260220}"
AGENTIC_EXPLORE_BUDGET="${AGENTIC_EXPLORE_BUDGET:-8}"
AGENTIC_EXPLORE_BUILD="${AGENTIC_EXPLORE_BUILD:-1}"
AGENTIC_EXPLORE_INSTALL="${AGENTIC_EXPLORE_INSTALL:-1}"
AGENTIC_EXPLORE_FAIL_ON_CRITICAL="${AGENTIC_EXPLORE_FAIL_ON_CRITICAL:-1}"
AGENTIC_EXPLORE_ARTIFACT_DIR="${AGENTIC_EXPLORE_ARTIFACT_DIR:-${APP_DIR}/.agentic_artifacts/agentic_explore_$(date +%Y%m%d_%H%M%S)}"
AGENTIC_BUNDLE_ID="${AGENTIC_BUNDLE_ID:-com.yamadacoach.app}"

if ! [[ "$AGENTIC_EXPLORE_BUDGET" =~ ^[0-9]+$ ]]; then
  echo "error: AGENTIC_EXPLORE_BUDGET must be an integer >= 0." >&2
  exit 1
fi

if ! [[ "$AGENTIC_EXPLORE_BUILD" =~ ^[01]$ ]]; then
  echo "error: AGENTIC_EXPLORE_BUILD must be 0 or 1." >&2
  exit 1
fi

if ! [[ "$AGENTIC_EXPLORE_INSTALL" =~ ^[01]$ ]]; then
  echo "error: AGENTIC_EXPLORE_INSTALL must be 0 or 1." >&2
  exit 1
fi

if ! [[ "$AGENTIC_EXPLORE_FAIL_ON_CRITICAL" =~ ^[01]$ ]]; then
  echo "error: AGENTIC_EXPLORE_FAIL_ON_CRITICAL must be 0 or 1." >&2
  exit 1
fi

if [ ! -f "$AGENTIC_EXPLORE_SCENARIOS" ]; then
  echo "error: scenario file not found: $AGENTIC_EXPLORE_SCENARIOS" >&2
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
if ! command -v xcrun >/dev/null 2>&1; then
  echo "error: xcrun is required." >&2
  exit 1
fi

mkdir -p "$AGENTIC_EXPLORE_ARTIFACT_DIR"
mkdir -p "$AGENTIC_EXPLORE_ARTIFACT_DIR/screenshots"
mkdir -p "$AGENTIC_EXPLORE_ARTIFACT_DIR/logs"

SELECTED_SCENARIOS_JSON="$AGENTIC_EXPLORE_ARTIFACT_DIR/selected_scenarios.json"
RUN_LIST_TSV="$AGENTIC_EXPLORE_ARTIFACT_DIR/run_list.tsv"
SCENARIO_RECORDS="$AGENTIC_EXPLORE_ARTIFACT_DIR/scenarios.ndjson"
ANOMALY_RECORDS="$AGENTIC_EXPLORE_ARTIFACT_DIR/anomalies.ndjson"
REPORT_PATH="$AGENTIC_EXPLORE_ARTIFACT_DIR/agentic_anomaly_report.json"
REPLAY_ENV="$AGENTIC_EXPLORE_ARTIFACT_DIR/replay.env"
REPLAY_SCRIPT="$AGENTIC_EXPLORE_ARTIFACT_DIR/replay.sh"

get_booted_udid() {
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
}

ensure_booted_simulator() {
  local udid
  udid="$(get_booted_udid)"
  if [ -n "$udid" ]; then
    echo "$udid"
    return
  fi

  local fallback_device="iPhone 16"
  xcrun simctl boot "$fallback_device" >/dev/null 2>&1 || true
  udid="$(get_booted_udid)"
  if [ -z "$udid" ]; then
    echo "error: failed to boot a simulator." >&2
    exit 1
  fi
  xcrun simctl bootstatus "$udid" -b >/dev/null 2>&1 || true
  echo "$udid"
}

python3 - "$AGENTIC_EXPLORE_SCENARIOS" "$AGENTIC_EXPLORE_SEED" "$AGENTIC_EXPLORE_BUDGET" "$SELECTED_SCENARIOS_JSON" "$RUN_LIST_TSV" <<'PY'
import json
import random
import sys
from pathlib import Path

source = Path(sys.argv[1])
seed = sys.argv[2]
budget = int(sys.argv[3])
selected_out = Path(sys.argv[4])
run_list_out = Path(sys.argv[5])

payload = json.loads(source.read_text(encoding="utf-8"))
scenarios = payload.get("scenarios")
if not isinstance(scenarios, list) or not scenarios:
    raise SystemExit("scenario file must contain a non-empty 'scenarios' array")

normalized = []
seen_ids: set[str] = set()
for index, scenario in enumerate(scenarios, start=1):
    if not isinstance(scenario, dict):
        raise SystemExit(f"scenario[{index}] must be an object")
    scenario_id = scenario.get("id") or f"scenario_{index:03d}"
    if scenario_id in seen_ids:
        raise SystemExit(f"duplicate scenario id: {scenario_id}")
    seen_ids.add(scenario_id)
    screen = scenario.get("screen", "home")
    mock_variant = scenario.get("mock_variant", "default")
    deep_link = scenario.get("deep_link", "")
    normalized.append(
        {
            "id": str(scenario_id),
            "screen": str(screen),
            "mock_variant": str(mock_variant),
            "deep_link": str(deep_link),
        }
    )

rng = random.Random(seed)
rng.shuffle(normalized)
if budget > 0:
    normalized = normalized[:budget]

selected_out.write_text(
    json.dumps(normalized, ensure_ascii=True, indent=2, sort_keys=True) + "\n",
    encoding="utf-8",
)

lines: list[str] = []
for scenario in normalized:
    lines.append(
        "\t".join(
            [
                scenario["id"],
                scenario["screen"],
                scenario["mock_variant"],
                scenario["deep_link"],
            ]
        )
    )
run_list_out.write_text("\n".join(lines) + "\n", encoding="utf-8")
PY

cat >"$REPLAY_ENV" <<EOF
AGENTIC_EXPLORE_SCENARIOS=$AGENTIC_EXPLORE_SCENARIOS
AGENTIC_EXPLORE_SEED=$AGENTIC_EXPLORE_SEED
AGENTIC_EXPLORE_BUDGET=$AGENTIC_EXPLORE_BUDGET
AGENTIC_EXPLORE_BUILD=$AGENTIC_EXPLORE_BUILD
AGENTIC_EXPLORE_INSTALL=$AGENTIC_EXPLORE_INSTALL
AGENTIC_EXPLORE_FAIL_ON_CRITICAL=$AGENTIC_EXPLORE_FAIL_ON_CRITICAL
EOF

cat >"$REPLAY_SCRIPT" <<EOF
#!/usr/bin/env bash
cd "$APP_DIR"
AGENTIC_EXPLORE_SCENARIOS="$AGENTIC_EXPLORE_SCENARIOS" \
AGENTIC_EXPLORE_SEED="$AGENTIC_EXPLORE_SEED" \
AGENTIC_EXPLORE_BUDGET="$AGENTIC_EXPLORE_BUDGET" \
AGENTIC_EXPLORE_BUILD="$AGENTIC_EXPLORE_BUILD" \
AGENTIC_EXPLORE_INSTALL="$AGENTIC_EXPLORE_INSTALL" \
AGENTIC_EXPLORE_FAIL_ON_CRITICAL="$AGENTIC_EXPLORE_FAIL_ON_CRITICAL" \
./scripts/agentic-ui-explore.sh
EOF
chmod +x "$REPLAY_SCRIPT"

if [ "$AGENTIC_EXPLORE_BUILD" -eq 1 ]; then
  echo "Building app for agentic exploration..."
  "$APP_DIR/scripts/build.sh" build --quiet
fi

SIMULATOR_UDID="$(ensure_booted_simulator)"
echo "Agentic exploration simulator: $SIMULATOR_UDID"

if [ "$AGENTIC_EXPLORE_INSTALL" -eq 1 ]; then
  echo "Installing app on simulator..."
  "$APP_DIR/scripts/sim.sh" install >/dev/null
fi

rm -f "$SCENARIO_RECORDS" "$ANOMALY_RECORDS"
touch "$SCENARIO_RECORDS" "$ANOMALY_RECORDS"

scenario_index=0
while IFS=$'\t' read -r scenario_id screen mock_variant deep_link; do
  [ -n "${scenario_id:-}" ] || continue
  scenario_index=$((scenario_index + 1))
  echo "[$scenario_index] scenario=$scenario_id screen=$screen variant=$mock_variant"

  screenshot_before="$AGENTIC_EXPLORE_ARTIFACT_DIR/screenshots/${scenario_id}_before.png"
  screenshot_after="$AGENTIC_EXPLORE_ARTIFACT_DIR/screenshots/${scenario_id}_after.png"
  log_path="$AGENTIC_EXPLORE_ARTIFACT_DIR/logs/${scenario_id}.log"
  launch_log="$AGENTIC_EXPLORE_ARTIFACT_DIR/logs/${scenario_id}_launch.log"

  xcrun simctl terminate "$SIMULATOR_UDID" "$AGENTIC_BUNDLE_ID" >/dev/null 2>&1 || true
  sleep 1

  launch_exit=0
  if ! xcrun simctl launch "$SIMULATOR_UDID" "$AGENTIC_BUNDLE_ID" \
    --ui-testing \
    --mock-data \
    --mock-variant "$mock_variant" \
    --screen "$screen" >"$launch_log" 2>&1; then
    launch_exit=$?
  fi
  sleep 2

  xcrun simctl io "$SIMULATOR_UDID" screenshot "$screenshot_before" >/dev/null 2>&1 || true

  if [ -n "${deep_link:-}" ]; then
    xcrun simctl openurl "$SIMULATOR_UDID" "$deep_link" >/dev/null 2>&1 || true
    sleep 1
    xcrun simctl io "$SIMULATOR_UDID" screenshot "$screenshot_after" >/dev/null 2>&1 || true
  fi

  xcrun simctl spawn "$SIMULATOR_UDID" log show --last 3m --style compact \
    --predicate 'process == "YamadaCoachApp"' >"$log_path" 2>/dev/null || true

  jq -nc \
    --arg id "$scenario_id" \
    --arg screen "$screen" \
    --arg mock_variant "$mock_variant" \
    --arg deep_link "$deep_link" \
    --arg screenshot_before "$screenshot_before" \
    --arg screenshot_after "$screenshot_after" \
    --arg log_path "$log_path" \
    '{
      id: $id,
      screen: $screen,
      mock_variant: $mock_variant,
      deep_link: $deep_link,
      artifacts: {
        screenshot_before: $screenshot_before,
        screenshot_after: $screenshot_after,
        log_path: $log_path
      }
    }' >>"$SCENARIO_RECORDS"

  repro_command="AGENTIC_EXPLORE_SEED=$AGENTIC_EXPLORE_SEED AGENTIC_EXPLORE_BUDGET=$AGENTIC_EXPLORE_BUDGET ./scripts/agentic-ui-explore.sh"

  if [ "$launch_exit" -ne 0 ]; then
    jq -nc \
      --arg id "anomaly_${scenario_id}_launch" \
      --arg scenario_id "$scenario_id" \
      --arg repro_command "$repro_command" \
      --arg screenshot "$screenshot_before" \
      --arg log_path "$launch_log" \
      '{
        id: $id,
        scenario_id: $scenario_id,
        severity: "critical",
        category: "launch_failure",
        summary: "simctl launch failed for scenario",
        reproducibility: "always",
        trace_links: {
          screenshot: $screenshot,
          log_path: $log_path
        },
        suspected_modules: [
          "YamadaCoachApp/App/YamadaCoachApp.swift",
          "YamadaCoachApp/App/AppState.swift"
        ],
        repro_command: $repro_command
      }' >>"$ANOMALY_RECORDS"
  fi

  if [ ! -s "$screenshot_before" ]; then
    jq -nc \
      --arg id "anomaly_${scenario_id}_screenshot" \
      --arg scenario_id "$scenario_id" \
      --arg repro_command "$repro_command" \
      --arg screenshot "$screenshot_before" \
      --arg log_path "$log_path" \
      '{
        id: $id,
        scenario_id: $scenario_id,
        severity: "high",
        category: "artifact_missing",
        summary: "screenshot capture missing or zero-byte",
        reproducibility: "always",
        trace_links: {
          screenshot: $screenshot,
          log_path: $log_path
        },
        suspected_modules: [
          "scripts/agentic-ui-explore.sh",
          "scripts/sim.sh"
        ],
        repro_command: $repro_command
      }' >>"$ANOMALY_RECORDS"
  fi

  if rg -q "Fatal error|Assertion failed|uncaught exception|EXC_BAD_ACCESS" "$log_path" 2>/dev/null; then
    jq -nc \
      --arg id "anomaly_${scenario_id}_runtime" \
      --arg scenario_id "$scenario_id" \
      --arg repro_command "$repro_command" \
      --arg screenshot "$screenshot_before" \
      --arg log_path "$log_path" \
      '{
        id: $id,
        scenario_id: $scenario_id,
        severity: "critical",
        category: "runtime_crash_signal",
        summary: "runtime crash signal detected in simulator log",
        reproducibility: "intermittent",
        trace_links: {
          screenshot: $screenshot,
          log_path: $log_path
        },
        suspected_modules: [
          "YamadaCoachApp/App/RootView.swift",
          "YamadaCoachApp/Core/Networking/APIClient.swift"
        ],
        repro_command: $repro_command
      }' >>"$ANOMALY_RECORDS"
  fi
done <"$RUN_LIST_TSV"

python3 - "$SCENARIO_RECORDS" "$ANOMALY_RECORDS" "$REPORT_PATH" "$AGENTIC_EXPLORE_SEED" <<'PY'
import json
import sys
from datetime import datetime, timezone
from pathlib import Path

scenario_records = Path(sys.argv[1])
anomaly_records = Path(sys.argv[2])
report_path = Path(sys.argv[3])
seed = sys.argv[4]

def load_ndjson(path: Path) -> list[dict]:
    rows: list[dict] = []
    for line in path.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if not line:
            continue
        rows.append(json.loads(line))
    return rows

scenarios = load_ndjson(scenario_records)
anomalies = load_ndjson(anomaly_records)

severity_buckets = {"critical": 0, "high": 0, "medium": 0, "low": 0}
for anomaly in anomalies:
    severity = anomaly.get("severity", "low")
    if severity in severity_buckets:
        severity_buckets[severity] += 1

payload = {
    "schema_version": "agentic_anomaly_report_v1",
    "generated_at": datetime.now(timezone.utc).isoformat(),
    "seed": seed,
    "runner": {
        "name": "scripts/agentic-ui-explore.sh",
        "version": "v1",
    },
    "summary": {
        "scenario_count": len(scenarios),
        "anomaly_count": len(anomalies),
        "critical_count": severity_buckets["critical"],
        "high_count": severity_buckets["high"],
        "medium_count": severity_buckets["medium"],
        "low_count": severity_buckets["low"],
    },
    "scenarios": scenarios,
    "anomalies": anomalies,
}

report_path.write_text(
    json.dumps(payload, ensure_ascii=True, indent=2, sort_keys=True) + "\n",
    encoding="utf-8",
)
PY

python3 "$APP_DIR/scripts/validate_agentic_anomaly_report.py" --report "$REPORT_PATH"

critical_count="$(jq -r '.summary.critical_count // 0' "$REPORT_PATH")"
echo "Agentic explore report: $REPORT_PATH"
echo "Critical anomalies: $critical_count"

if [ "$AGENTIC_EXPLORE_FAIL_ON_CRITICAL" -eq 1 ] && [ "$critical_count" -gt 0 ]; then
  echo "error: critical anomalies detected." >&2
  exit 1
fi

echo "Agentic exploration completed."
