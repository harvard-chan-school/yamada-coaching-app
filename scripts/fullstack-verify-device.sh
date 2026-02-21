#!/usr/bin/env bash
#
# scripts/fullstack-verify-device.sh
# Device-only Stage B (`T179`) verification:
#   1) boot backend with isolated env/db
#   2) (optional) run backend phase1 smoke + contract suite
#   3) run iOS device-only APNs/Live Activity E2E tests
#   4) process APNs outbox and verify delivery path
#
# Options:
#   - DEVICE_E2E_ITERATIONS (default: 1)
#   - DEVICE_E2E_APNS_MODE (default: mock; one of mock/auto/curl)
#   - DEVICE_E2E_RUN_CONTRACT (default: 1; 0/1 true/false)
#   - DEVICE_E2E_RUN_LIVE_API (default: 1; run APILiveIntegrationTests on device)
#   - DEVICE_E2E_RUN_UI_SMOKE (default: 1; run YamadaCoachAppUITests except priming helper)
#   - DEVICE_E2E_INCLUDE_MEAL_ANALYSIS (default: 0; include upload/stream in live API suite)
#   - DEVICE_E2E_ROUTE_SCREEN (default: log)
#   - DEVICE_E2E_PRIME_NOTIFICATION_PERMISSION (default: 1; run UI priming once)
#   - DEVICE_E2E_ENFORCE_UI_AUTOMATION (default: 1; fail when UI automation mode is unavailable)
#   - DEVICE_TARGET_UDID (optional; explicit physical device UDID)
#   - XCODE_DEVICE_DESTINATION (optional: platform=iOS,id=<UDID>)
#   - YAMADA_DEVICE_PUSH_TOKEN (optional; defaults to synthetic token)
#   - YAMADA_DEVICE_LIVE_ACTIVITY_PUSH_TOKEN (optional; defaults to synthetic token)
#   - YAMADA_TEST_AUTH_SECRET (optional; default in script)
#   - YAMADA_TEST_USER_ID (optional; default in script)
#   - YAMADA_TEST_MEAL_API_URL (optional; defaults to backend URL)
#   - FULLSTACK_KEEP_TMP=1 to retain temp directory
#

set -euo pipefail

APP_DIR="$(cd "$(dirname "$0")/.." && pwd)"
BACKEND_DIR="${YAMADA_BACKEND_DIR:-/Users/odasoya/yamada_coaching_backend}"
CONTRACT_TEST_MANIFEST="${APP_DIR}/scripts/fullstack_backend_contract_tests.txt"
BACKEND_BIND_HOST="${YAMADA_BACKEND_BIND_HOST:-0.0.0.0}"
BACKEND_HOST="${YAMADA_BACKEND_HOST:-}"
BACKEND_PORT="${YAMADA_BACKEND_PORT:-}"
BACKEND_URL=""
MEAL_API_URL="${YAMADA_TEST_MEAL_API_URL:-}"
DEVICE_TARGET_UDID="${DEVICE_TARGET_UDID:-}"
DEVICE_INVENTORY_JSON="[]"
DEVICE_DESTINATION_SOURCE="auto"

DERIVED_DATA="${APP_DIR}/DerivedData"
PROJECT="${APP_DIR}/YamadaCoachApp.xcodeproj"
SCHEME="YamadaCoachApp"
BASE_XCTESTRUN_PATH=""

if [ ! -d "$BACKEND_DIR" ]; then
    echo "error: backend directory not found: $BACKEND_DIR" >&2
    exit 1
fi

if [ -x "$BACKEND_DIR/.venv/bin/python" ]; then
    BACKEND_PYTHON="$BACKEND_DIR/.venv/bin/python"
else
    BACKEND_PYTHON="$(command -v python3 || true)"
fi

if [ -z "${BACKEND_PYTHON:-}" ]; then
    echo "error: python runtime not found for backend tests." >&2
    exit 1
fi

if ! command -v jq >/dev/null 2>&1; then
    echo "error: jq is required." >&2
    exit 1
fi

if ! command -v xcrun >/dev/null 2>&1; then
    echo "error: xcrun is required." >&2
    exit 1
fi

detect_host_for_device() {
    if [ -n "${BACKEND_HOST:-}" ]; then
        echo "$BACKEND_HOST"
        return
    fi

    /usr/bin/python3 - <<'PY'
import ipaddress
import re
import subprocess
import sys

try:
    ifconfig_output = subprocess.check_output(["ifconfig"], text=True)
except Exception:
    print("127.0.0.1")
    raise SystemExit(0)

blocks = re.split(r"\n(?=\S)", ifconfig_output)
candidates: list[tuple[int, str, str]] = []
for block in blocks:
    lines = [line.rstrip() for line in block.splitlines() if line.strip()]
    if not lines:
        continue

    iface = lines[0].split(":", 1)[0]
    status = "unknown"
    ipv4_list: list[str] = []
    for line in lines[1:]:
        stripped = line.strip()
        if stripped.startswith("status:"):
            status = stripped.split(":", 1)[1].strip().lower()
        elif stripped.startswith("inet "):
            parts = stripped.split()
            if len(parts) >= 2:
                ipv4_list.append(parts[1])

    if status != "active":
        continue

    for ipv4 in ipv4_list:
        if ipv4.startswith("127."):
            continue
        try:
            addr = ipaddress.ip_address(ipv4)
        except ValueError:
            continue
        if addr.is_loopback:
            continue

        # Prefer a USB-like link-local address first because physical-device E2E
        # often runs over direct USB transport rather than shared Wi-Fi LAN.
        if ipv4.startswith("169.254."):
            score = 10
        elif iface == "en0":
            score = 20
        elif addr.is_private:
            score = 30
        else:
            score = 80
        candidates.append((score, iface, ipv4))

if not candidates:
    print("127.0.0.1")
    raise SystemExit(0)

candidates.sort(key=lambda item: item)
print(candidates[0][2])
PY
}

if [ -z "${BACKEND_HOST:-}" ]; then
    BACKEND_HOST="$(detect_host_for_device)"
fi

if [ "$BACKEND_HOST" = "127.0.0.1" ] || [ "$BACKEND_HOST" = "localhost" ]; then
    echo "error: BACKEND_HOST resolved to loopback ($BACKEND_HOST)." >&2
    echo "hint: set YAMADA_BACKEND_HOST to a LAN IP reachable from the physical device." >&2
    exit 1
fi

if [ -z "${BACKEND_PORT:-}" ]; then
    BACKEND_PORT="$(
        "$BACKEND_PYTHON" - <<'PY'
import socket

with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as sock:
    sock.bind(("127.0.0.1", 0))
    print(sock.getsockname()[1])
PY
    )"
fi

if command -v lsof >/dev/null 2>&1 && lsof -iTCP:"$BACKEND_PORT" -sTCP:LISTEN >/dev/null 2>&1; then
    echo "error: backend port ${BACKEND_PORT} is already in use." >&2
    exit 1
fi

BACKEND_URL="http://${BACKEND_HOST}:${BACKEND_PORT}"

parse_bool() {
    local raw="${1:-0}"
    case "$(echo "$raw" | tr '[:upper:]' '[:lower:]')" in
        1|true|yes|on) echo "1" ;;
        0|false|no|off) echo "0" ;;
        *)
            echo "error: invalid boolean value: $raw" >&2
            exit 1
            ;;
    esac
}

load_backend_contract_tests() {
    if [ ! -f "$CONTRACT_TEST_MANIFEST" ]; then
        echo "error: backend contract test manifest not found: $CONTRACT_TEST_MANIFEST" >&2
        exit 1
    fi

    BACKEND_CONTRACT_TESTS=()
    while IFS= read -r test_path; do
        BACKEND_CONTRACT_TESTS+=("$test_path")
    done < <(grep -Ev '^[[:space:]]*(#|$)' "$CONTRACT_TEST_MANIFEST")

    if [ "${#BACKEND_CONTRACT_TESTS[@]}" -eq 0 ]; then
        echo "error: backend contract test manifest is empty: $CONTRACT_TEST_MANIFEST" >&2
        exit 1
    fi
}

detect_device_destination() {
    if [ -n "${XCODE_DEVICE_DESTINATION:-}" ]; then
        DEVICE_DESTINATION_SOURCE="XCODE_DEVICE_DESTINATION"
        echo "$XCODE_DEVICE_DESTINATION"
        return
    fi
    if [ -n "${XCODE_TEST_DESTINATION:-}" ]; then
        if echo "$XCODE_TEST_DESTINATION" | grep -q "platform=iOS" \
            && ! echo "$XCODE_TEST_DESTINATION" | grep -q "Simulator"; then
            DEVICE_DESTINATION_SOURCE="XCODE_TEST_DESTINATION"
            echo "$XCODE_TEST_DESTINATION"
            return
        fi
    fi

    local xctrace_devices
    xctrace_devices="$(xcrun xctrace list devices 2>/dev/null || true)"

    DEVICE_INVENTORY_JSON="$(
        printf '%s\n' "$xctrace_devices" | /usr/bin/python3 -c '
import json
import re
import sys

section = None
devices = []
for raw in sys.stdin:
    line = raw.strip()
    if line.startswith("== ") and line.endswith(" =="):
        section = line[3:-3].strip().lower()
        continue
    if section != "devices":
        continue
    if not line or "Simulator" in line:
        continue
    m = re.search(r"\(([0-9A-Fa-f-]{8,})\)\s*$", line)
    if not m:
        continue
    name = line[: m.start()].strip()
    if "Mac" in name:
        continue
    devices.append({"name": name, "udid": m.group(1)})

print(json.dumps(devices, ensure_ascii=True, separators=(",", ":")))
'
    )"
    DEVICE_INVENTORY_JSON="$(jq -c 'sort_by(.name, .udid)' <<<"$DEVICE_INVENTORY_JSON")"

    local device_count
    device_count="$(jq 'length' <<<"$DEVICE_INVENTORY_JSON")"
    if [ "${device_count}" -eq 0 ]; then
        echo "error: no online physical iOS device found." >&2
        echo "hint: connect/unlock a device and trust this Mac, or set XCODE_DEVICE_DESTINATION." >&2
        exit 1
    fi

    if [ -n "${DEVICE_TARGET_UDID:-}" ]; then
        local matched_count
        matched_count="$(jq --arg udid "$DEVICE_TARGET_UDID" '[.[] | select(.udid == $udid)] | length' <<<"$DEVICE_INVENTORY_JSON")"
        if [ "${matched_count}" -eq 0 ]; then
            echo "error: DEVICE_TARGET_UDID (${DEVICE_TARGET_UDID}) not found among connected devices." >&2
            jq -r '.[] | "- \(.name) (\(.udid))"' <<<"$DEVICE_INVENTORY_JSON" >&2
            exit 1
        fi
        DEVICE_DESTINATION_SOURCE="DEVICE_TARGET_UDID"
        echo "platform=iOS,id=${DEVICE_TARGET_UDID}"
        return
    fi

    local device_udid
    if [ "${device_count}" -gt 1 ]; then
        device_udid="$(jq -r 'sort_by(.name, .udid) | .[0].udid' <<<"$DEVICE_INVENTORY_JSON")"
        DEVICE_DESTINATION_SOURCE="auto_deterministic_multi_device"
        echo "warning: multiple physical devices are connected; auto-selecting deterministic first device (${device_udid})." >&2
        echo "hint: set DEVICE_TARGET_UDID=${device_udid} to pin the same target explicitly." >&2
        jq -r '.[] | "- \(.name) (\(.udid))"' <<<"$DEVICE_INVENTORY_JSON" >&2
        echo "platform=iOS,id=${device_udid}"
        return
    fi

    device_udid="$(jq -r '.[0].udid' <<<"$DEVICE_INVENTORY_JSON")"
    DEVICE_DESTINATION_SOURCE="auto_single_device"
    echo "platform=iOS,id=${device_udid}"
}

wait_for_backend() {
    local max_attempts=90
    local attempt=1
    while [ "$attempt" -le "$max_attempts" ]; do
        if [ -n "$BACKEND_PID" ] && ! kill -0 "$BACKEND_PID" >/dev/null 2>&1; then
            return 2
        fi
        if curl -fsS "${BACKEND_URL}/health" >/dev/null 2>&1; then
            return 0
        fi
        sleep 1
        attempt=$((attempt + 1))
    done
    return 1
}

xcresult_summary_json() {
    local result_bundle="$1"
    if xcrun xcresulttool get test-results summary --path "$result_bundle" --format json >/dev/null 2>&1; then
        xcrun xcresulttool get test-results summary --path "$result_bundle" --format json
    else
        xcrun xcresulttool get test-results summary --path "$result_bundle"
    fi
}

assert_xcresult_quality() {
    local result_bundle="$1"
    local lane_name="$2"

    if [ ! -d "$result_bundle" ]; then
        echo "error: ${lane_name} did not produce xcresult bundle: $result_bundle" >&2
        exit 1
    fi

    local summary_json
    summary_json="$(xcresult_summary_json "$result_bundle")"

    local passed failed skipped result
    passed="$(jq -r '.passedTests // 0' <<<"$summary_json")"
    failed="$(jq -r '.failedTests // 0' <<<"$summary_json")"
    skipped="$(jq -r '.skippedTests // 0' <<<"$summary_json")"
    result="$(jq -r '.result // "unknown"' <<<"$summary_json")"

    echo "${lane_name}: result=${result}, passed=${passed}, failed=${failed}, skipped=${skipped}"

    if [ "${failed}" -gt 0 ]; then
        echo "error: ${lane_name} contains failed tests." >&2
        exit 1
    fi

    if [ "${passed}" -le 0 ]; then
        echo "error: ${lane_name} contains zero passing tests." >&2
        exit 1
    fi

    if [ "${skipped}" -gt 0 ]; then
        echo "error: ${lane_name} contains skipped tests (false-green prevention)." >&2
        exit 1
    fi
}

TMP_DIR="$(mktemp -d "${APP_DIR}/.fullstack_tmp.device.XXXXXX")"
ARTIFACT_DIR="${TMP_DIR}/artifacts"
BACKEND_LOG="${TMP_DIR}/backend.log"
CONTRACT_JUNIT_XML="${ARTIFACT_DIR}/backend-device-contract.junit.xml"
BACKEND_DB_PATH="${TMP_DIR}/device_fullstack.sqlite"
DEVICE_TEST_CONFIG_PATH="${YAMADA_DEVICE_E2E_CONFIG_PATH:-${TMP_DIR}/device_e2e_config.json}"
BACKEND_PID=""

mkdir -p "$ARTIFACT_DIR"

cleanup() {
    if [ -f "$BACKEND_LOG" ]; then
        cp "$BACKEND_LOG" "$ARTIFACT_DIR/backend.log" >/dev/null 2>&1 || true
    fi

    if [ -n "$BACKEND_PID" ] && kill -0 "$BACKEND_PID" >/dev/null 2>&1; then
        kill "$BACKEND_PID" >/dev/null 2>&1 || true
        wait "$BACKEND_PID" >/dev/null 2>&1 || true
    fi

    if [ "${FULLSTACK_KEEP_TMP:-0}" = "1" ]; then
        echo "Retained temp dir: $TMP_DIR"
        echo "Backend log: $BACKEND_LOG"
        echo "Artifacts dir: $ARTIFACT_DIR"
        echo "Device test config: $DEVICE_TEST_CONFIG_PATH"
    else
        if [ "$DEVICE_TEST_CONFIG_PATH" = "${TMP_DIR}/device_e2e_config.json" ]; then
            rm -f "$DEVICE_TEST_CONFIG_PATH"
        fi
        rm -rf "$TMP_DIR"
    fi
}
trap cleanup EXIT

DEVICE_E2E_ITERATIONS="${DEVICE_E2E_ITERATIONS:-1}"
DEVICE_E2E_APNS_MODE="${DEVICE_E2E_APNS_MODE:-mock}"
DEVICE_E2E_RUN_CONTRACT="$(parse_bool "${DEVICE_E2E_RUN_CONTRACT:-1}")"
DEVICE_E2E_RUN_LIVE_API="$(parse_bool "${DEVICE_E2E_RUN_LIVE_API:-1}")"
DEVICE_E2E_RUN_UI_SMOKE="$(parse_bool "${DEVICE_E2E_RUN_UI_SMOKE:-1}")"
DEVICE_E2E_INCLUDE_MEAL_ANALYSIS="$(parse_bool "${DEVICE_E2E_INCLUDE_MEAL_ANALYSIS:-0}")"
DEVICE_E2E_ROUTE_SCREEN="${DEVICE_E2E_ROUTE_SCREEN:-log}"
DEVICE_E2E_PRIME_NOTIFICATION_PERMISSION="$(parse_bool "${DEVICE_E2E_PRIME_NOTIFICATION_PERMISSION:-1}")"
DEVICE_E2E_ENFORCE_UI_AUTOMATION="$(parse_bool "${DEVICE_E2E_ENFORCE_UI_AUTOMATION:-1}")"
AUTH_SECRET="${YAMADA_TEST_AUTH_SECRET:-fullstack-auth-secret-2026}"
TEST_USER_ID_PREFIX="${YAMADA_TEST_USER_ID:-ios_device_e2e}"
DEVICE_PUSH_TOKEN="${YAMADA_DEVICE_PUSH_TOKEN:-$(printf 'a%.0s' {1..64})}"
DEVICE_LIVE_ACTIVITY_PUSH_TOKEN="${YAMADA_DEVICE_LIVE_ACTIVITY_PUSH_TOKEN:-$(printf 'b%.0s' {1..64})}"
APNS_ALERT_TOPIC="${APNS_ALERT_TOPIC:-com.yamadacoach.app}"
APNS_LIVE_ACTIVITY_TOPIC="${APNS_LIVE_ACTIVITY_TOPIC:-com.yamadacoach.app.push-type.liveactivity}"
DESTINATION="$(detect_device_destination)"

if ! [[ "$DEVICE_E2E_ITERATIONS" =~ ^[1-9][0-9]*$ ]]; then
    echo "error: DEVICE_E2E_ITERATIONS must be a positive integer." >&2
    exit 1
fi

if [ -z "${MEAL_API_URL:-}" ]; then
    MEAL_API_URL="$BACKEND_URL"
fi

METADATA_FILE="${ARTIFACT_DIR}/device-e2e-metadata.env"
DEVICE_INVENTORY_FILE="${ARTIFACT_DIR}/device-inventory.json"
REPRO_FILE="${ARTIFACT_DIR}/repro-command.sh"

printf '%s\n' "$DEVICE_INVENTORY_JSON" >"$DEVICE_INVENTORY_FILE"

DESTINATION_DEVICE_UDID="$(echo "$DESTINATION" | sed -n 's/.*id=\([^,]*\).*/\1/p')"

cat >"$METADATA_FILE" <<EOF
BACKEND_DIR=${BACKEND_DIR}
BACKEND_BIND_HOST=${BACKEND_BIND_HOST}
BACKEND_HOST=${BACKEND_HOST}
BACKEND_PORT=${BACKEND_PORT}
BACKEND_URL=${BACKEND_URL}
MEAL_API_URL=${MEAL_API_URL}
DESTINATION=${DESTINATION}
DESTINATION_DEVICE_UDID=${DESTINATION_DEVICE_UDID}
DESTINATION_SOURCE=${DEVICE_DESTINATION_SOURCE}
DEVICE_E2E_ITERATIONS=${DEVICE_E2E_ITERATIONS}
DEVICE_E2E_APNS_MODE=${DEVICE_E2E_APNS_MODE}
DEVICE_E2E_RUN_CONTRACT=${DEVICE_E2E_RUN_CONTRACT}
DEVICE_E2E_RUN_LIVE_API=${DEVICE_E2E_RUN_LIVE_API}
DEVICE_E2E_RUN_UI_SMOKE=${DEVICE_E2E_RUN_UI_SMOKE}
DEVICE_E2E_INCLUDE_MEAL_ANALYSIS=${DEVICE_E2E_INCLUDE_MEAL_ANALYSIS}
DEVICE_E2E_ROUTE_SCREEN=${DEVICE_E2E_ROUTE_SCREEN}
DEVICE_E2E_PRIME_NOTIFICATION_PERMISSION=${DEVICE_E2E_PRIME_NOTIFICATION_PERMISSION}
DEVICE_E2E_ENFORCE_UI_AUTOMATION=${DEVICE_E2E_ENFORCE_UI_AUTOMATION}
EOF

cat >"$REPRO_FILE" <<EOF
#!/usr/bin/env bash
cd "$APP_DIR"
FULLSTACK_KEEP_TMP=1 \\
DEVICE_E2E_ITERATIONS=${DEVICE_E2E_ITERATIONS} \\
DEVICE_E2E_APNS_MODE=${DEVICE_E2E_APNS_MODE} \\
DEVICE_E2E_RUN_CONTRACT=${DEVICE_E2E_RUN_CONTRACT} \\
DEVICE_E2E_RUN_LIVE_API=${DEVICE_E2E_RUN_LIVE_API} \\
DEVICE_E2E_RUN_UI_SMOKE=${DEVICE_E2E_RUN_UI_SMOKE} \\
DEVICE_E2E_INCLUDE_MEAL_ANALYSIS=${DEVICE_E2E_INCLUDE_MEAL_ANALYSIS} \\
DEVICE_E2E_ROUTE_SCREEN=${DEVICE_E2E_ROUTE_SCREEN} \\
DEVICE_E2E_PRIME_NOTIFICATION_PERMISSION=${DEVICE_E2E_PRIME_NOTIFICATION_PERMISSION} \\
DEVICE_E2E_ENFORCE_UI_AUTOMATION=${DEVICE_E2E_ENFORCE_UI_AUTOMATION} \\
XCODE_DEVICE_DESTINATION="${DESTINATION}" \\
YAMADA_BACKEND_HOST="${BACKEND_HOST}" \\
YAMADA_BACKEND_PORT="${BACKEND_PORT}" \\
YAMADA_TEST_MEAL_API_URL="${MEAL_API_URL}" \\
YAMADA_BACKEND_DIR="${BACKEND_DIR}" \\
./scripts/fullstack-verify-device.sh
EOF
chmod +x "$REPRO_FILE"

echo "Starting backend on ${BACKEND_URL} ..."
(
    cd "$BACKEND_DIR"
    export DATABASE_URL="sqlite:///${BACKEND_DB_PATH}"
    export EVENTS_LOG_PATH="${TMP_DIR}/events.jsonl"
    export REQUIRE_AUTH="true"
    export AUTH_MODE="jwt"
    export RND_AUTH_SECRET="$AUTH_SECRET"
    export JWT_SECRET="${JWT_SECRET:-$AUTH_SECRET}"
    export USE_LLM="false"
    export REQUIRE_DB_MIGRATIONS="false"
    export REQUIRE_STATE_EXPERIMENT_KEYS="false"
    export APNS_SENDER_MODE="$DEVICE_E2E_APNS_MODE"
    export APNS_LIVE_ACTIVITY_TOPIC="$APNS_LIVE_ACTIVITY_TOPIC"
    "$BACKEND_PYTHON" -m uvicorn app.main:app --host "$BACKEND_BIND_HOST" --port "$BACKEND_PORT" \
        >"$BACKEND_LOG" 2>&1
) &
BACKEND_PID="$!"

wait_status=0
wait_for_backend || wait_status=$?
if [ "$wait_status" -ne 0 ]; then
    if [ "$wait_status" -eq 2 ]; then
        echo "error: backend process exited before health check completed." >&2
    else
        echo "error: backend did not become healthy in time." >&2
    fi
    tail -n 200 "$BACKEND_LOG" >&2 || true
    exit 1
fi

if [ "$DEVICE_E2E_RUN_CONTRACT" -eq 1 ]; then
    echo "Running backend phase1 smoke + contract suite..."
    (
        cd "$BACKEND_DIR"
        "$BACKEND_PYTHON" scripts/phase1_smoke.py
        load_backend_contract_tests
        "$BACKEND_PYTHON" -m pytest -q \
            --junitxml "$CONTRACT_JUNIT_XML" \
            "${BACKEND_CONTRACT_TESTS[@]}"
    )
fi

enqueue_route_push() {
    local user_id="$1"
    (
        cd "$BACKEND_DIR"
        export DATABASE_URL="sqlite:///${BACKEND_DB_PATH}"
        export DEVICE_E2E_USER_ID="$user_id"
        export DEVICE_E2E_PUSH_TOKEN="$DEVICE_PUSH_TOKEN"
        export DEVICE_E2E_ROUTE_SCREEN="$DEVICE_E2E_ROUTE_SCREEN"
        export DEVICE_E2E_APNS_ALERT_TOPIC="$APNS_ALERT_TOPIC"
        "$BACKEND_PYTHON" - <<'PY'
import os
import uuid
from core.db import configure_engine, init_db
from services.apns_outbox import enqueue_apns_message

db_url = os.environ["DATABASE_URL"]
configure_engine(db_url)
init_db()

user_id = os.environ["DEVICE_E2E_USER_ID"]
token = os.environ["DEVICE_E2E_PUSH_TOKEN"]
screen = os.environ["DEVICE_E2E_ROUTE_SCREEN"]
topic = os.environ["DEVICE_E2E_APNS_ALERT_TOPIC"]

payload = {
    "aps": {
        "alert": {"title": "Device E2E", "body": "Tap to verify route"},
        "sound": "default",
        "category": "COACH_MESSAGE",
    },
    "screen": screen,
    "data": {
        "screen": screen,
        "type": "coach_message",
        "notification_id": str(uuid.uuid4()),
    },
}

result = enqueue_apns_message(
    kind="push_notification",
    user_id=user_id,
    device_token=token,
    apns_topic=topic,
    apns_push_type="alert",
    payload=payload,
)
if not result.queued:
    raise SystemExit(f"route push enqueue failed: {result.errors}")
print(result.message_id)
PY
    )
}

ensure_active_todo_for_user() {
    local user_id="$1"
    (
        cd "$BACKEND_DIR"
        export DATABASE_URL="sqlite:///${BACKEND_DB_PATH}"
        export DEVICE_E2E_USER_ID="$user_id"
        "$BACKEND_PYTHON" - <<'PY'
from datetime import date
import os
from uuid import uuid4

from core.db import configure_engine, init_db, session_scope
from db import models
from services.state_store import get_or_create_plan_state, list_active_todos

db_url = os.environ["DATABASE_URL"]
user_id = os.environ["DEVICE_E2E_USER_ID"]

configure_engine(db_url)
init_db()

today = date.today().isoformat()
with session_scope() as session:
    existing = list_active_todos(session, user_id)
    if existing:
        todo = existing[0]
    else:
        todo = models.TodoInstance(
            todo_instance_id=f"e2e_todo_{uuid4().hex[:12]}",
            user_id=user_id,
            status="suggested",
            type="tactical",
            title="Device E2E Todo",
            instruction="Complete one healthy action today.",
        )
        session.add(todo)
        session.flush()

    plan = get_or_create_plan_state(session, user_id, today)
    if not plan.active_primary_todo_instance_id:
        plan.active_primary_todo_instance_id = todo.todo_instance_id
        plan.updated_by = "device_e2e_seed"
        plan.last_update_reason = "device_e2e_seed"
    session.flush()
    print(todo.todo_instance_id)
PY
    )
}

process_outbox_and_assert() {
    local output_json="$1"
    (
        cd "$BACKEND_DIR"
        export DATABASE_URL="sqlite:///${BACKEND_DB_PATH}"
        export REQUIRE_DB_MIGRATIONS="false"
        export APNS_SENDER_MODE="$DEVICE_E2E_APNS_MODE"
        "$BACKEND_PYTHON" jobs/process_apns_outbox.py --limit 50 >"$output_json"
    )

    "$BACKEND_PYTHON" - <<'PY' "$output_json"
import json
import sys

path = sys.argv[1]
with open(path, "r", encoding="utf-8") as f:
    result = json.load(f)

processed = int(result.get("processed") or 0)
sent = int(result.get("sent") or 0)
if processed < 1:
    raise SystemExit(f"APNs outbox processed={processed} (expected >=1)")
if sent < 1:
    raise SystemExit(f"APNs outbox sent={sent} (expected >=1)")
PY
}

build_device_tests_for_testing() {
    echo "Building iOS tests for physical-device execution..."
    xcodebuild build-for-testing \
        -project "$PROJECT" \
        -scheme "$SCHEME" \
        -destination "$DESTINATION" \
        -derivedDataPath "$DERIVED_DATA" \
        CODE_SIGNING_ALLOWED=YES \
        2>&1 | {
            if command -v xcpretty >/dev/null 2>&1; then
                xcpretty
            else
                cat
            fi
        }

    BASE_XCTESTRUN_PATH="$(
        find "$DERIVED_DATA/Build/Products" -name "*.xctestrun" -print -quit
    )"

    if [ -z "${BASE_XCTESTRUN_PATH:-}" ]; then
        echo "error: .xctestrun file not found under $DERIVED_DATA/Build/Products" >&2
        exit 1
    fi
}

inject_env_into_xctestrun() {
    local source_path="$1"
    local output_path="$2"
    local env_json="$3"

    "$BACKEND_PYTHON" - <<'PY' "$source_path" "$output_path" "$env_json"
import json
import plistlib
import sys
from pathlib import Path

source = Path(sys.argv[1])
output = Path(sys.argv[2])
env_values = json.loads(sys.argv[3])

if not source.exists():
    raise SystemExit(f"xctestrun file does not exist: {source}")

payload = plistlib.loads(source.read_bytes())
target_key = "YamadaCoachAppTests"
if target_key not in payload:
    raise SystemExit(f"target '{target_key}' not found in {source}")

target = payload[target_key]
environment = target.get("EnvironmentVariables")
if not isinstance(environment, dict):
    environment = {}
    target["EnvironmentVariables"] = environment

for key, value in env_values.items():
    environment[str(key)] = str(value)

output.write_bytes(plistlib.dumps(payload, fmt=plistlib.FMT_XML, sort_keys=False))
PY
}

prime_notification_permission_if_enabled() {
    if [ "$DEVICE_E2E_PRIME_NOTIFICATION_PERMISSION" -ne 1 ]; then
        return
    fi

    local result_bundle="${ARTIFACT_DIR}/ios-device-prime-notification.xcresult"
    local prime_log="${ARTIFACT_DIR}/ios-device-prime-notification.log"
    rm -rf "$result_bundle"
    rm -f "$prime_log"

    echo "Running notification-permission priming UI test..."
    set +e
    xcodebuild test-without-building \
        -xctestrun "$BASE_XCTESTRUN_PATH" \
        -destination "$DESTINATION" \
        -resultBundlePath "$result_bundle" \
        -only-testing:YamadaCoachAppUITests/YamadaCoachAppUITests/testPrimeNotificationPermission \
        CODE_SIGNING_ALLOWED=YES \
        2>&1 | tee "$prime_log" | {
            if command -v xcpretty >/dev/null 2>&1; then
                xcpretty --test
            else
                cat
            fi
        }
    local prime_status=$?
    set -e

    if [ "$prime_status" -ne 0 ]; then
        if grep -q "Timed out while enabling automation mode" "$prime_log"; then
            if [ "$DEVICE_E2E_ENFORCE_UI_AUTOMATION" -eq 1 ]; then
                echo "error: UI automation mode is unavailable on the connected device." >&2
                echo "hint: unlock device, keep it active, trust this Mac, and enable Developer > UI Automation." >&2
                echo "hint: override only for local debugging with DEVICE_E2E_ENFORCE_UI_AUTOMATION=0." >&2
                exit 1
            fi
            echo "warning: notification priming skipped (UI automation mode unavailable on device)." >&2
            echo "warning: continuing because DEVICE_E2E_ENFORCE_UI_AUTOMATION=0." >&2
            return
        fi
        echo "error: notification permission priming failed." >&2
        exit "$prime_status"
    fi

    assert_xcresult_quality "$result_bundle" "notification permission priming"
}

run_device_ui_smoke_if_enabled() {
    if [ "$DEVICE_E2E_RUN_UI_SMOKE" -ne 1 ]; then
        return
    fi

    local result_bundle="${ARTIFACT_DIR}/ios-device-ui-smoke.xcresult"
    rm -rf "$result_bundle"

    echo "Running device UI smoke suite..."
    xcodebuild test-without-building \
        -xctestrun "$BASE_XCTESTRUN_PATH" \
        -destination "$DESTINATION" \
        -resultBundlePath "$result_bundle" \
        -only-testing:YamadaCoachAppUITests \
        -skip-testing:YamadaCoachAppUITests/YamadaCoachAppUITests/testPrimeNotificationPermission \
        CODE_SIGNING_ALLOWED=YES \
        2>&1 | {
            if command -v xcpretty >/dev/null 2>&1; then
                xcpretty --test
            else
                cat
            fi
        }

    assert_xcresult_quality "$result_bundle" "device UI smoke suite"
}

echo "Running device fullstack E2E on: $DESTINATION"
build_device_tests_for_testing
prime_notification_permission_if_enabled
run_device_ui_smoke_if_enabled

for ((iteration = 1; iteration <= DEVICE_E2E_ITERATIONS; iteration++)); do
    user_id="${TEST_USER_ID_PREFIX}_it${iteration}"
    result_bundle_apns="${ARTIFACT_DIR}/ios-device-apns-it${iteration}.xcresult"
    result_bundle_live_api="${ARTIFACT_DIR}/ios-device-live-api-it${iteration}.xcresult"
    outbox_result="${ARTIFACT_DIR}/apns-outbox-it${iteration}.json"
    route_message_id_file="${ARTIFACT_DIR}/route-push-message-it${iteration}.txt"
    todo_seed_file="${ARTIFACT_DIR}/todo-seed-it${iteration}.txt"
    iteration_xctestrun="$(dirname "$BASE_XCTESTRUN_PATH")/ios-device-e2e-it${iteration}.xctestrun"

    device_env_json="$(
        "$BACKEND_PYTHON" - <<'PY' \
            "$BACKEND_URL" \
            "$MEAL_API_URL" \
            "$AUTH_SECRET" \
            "$user_id" \
            "$DEVICE_PUSH_TOKEN" \
            "$DEVICE_LIVE_ACTIVITY_PUSH_TOKEN" \
            "$DEVICE_E2E_ROUTE_SCREEN" \
            "$DEVICE_E2E_INCLUDE_MEAL_ANALYSIS"
import json
import sys

payload = {
    "YAMADA_DEVICE_E2E_TESTS": "1",
    "YAMADA_DEVICE_TEST_BACKEND_URL": sys.argv[1],
    "YAMADA_DEVICE_TEST_MEAL_API_URL": sys.argv[2],
    "YAMADA_DEVICE_TEST_AUTH_SECRET": sys.argv[3],
    "YAMADA_DEVICE_TEST_USER_ID": sys.argv[4],
    "YAMADA_DEVICE_PUSH_TOKEN": sys.argv[5],
    "YAMADA_DEVICE_LIVE_ACTIVITY_PUSH_TOKEN": sys.argv[6],
    "YAMADA_DEVICE_ROUTE_SCREEN": sys.argv[7],
    "YAMADA_LIVE_API_TESTS": "1",
    "YAMADA_TEST_BACKEND_URL": sys.argv[1],
    "YAMADA_TEST_MEAL_API_URL": sys.argv[2],
    "YAMADA_TEST_AUTH_SECRET": sys.argv[3],
    "YAMADA_TEST_USER_ID": sys.argv[4],
    "YAMADA_LIVE_INCLUDE_MEAL_ANALYSIS": sys.argv[8],
}
print(json.dumps(payload, ensure_ascii=True, separators=(",", ":")))
PY
    )"

    printf '%s\n' "$device_env_json" >"$DEVICE_TEST_CONFIG_PATH"
    chmod 600 "$DEVICE_TEST_CONFIG_PATH"

    todo_seed_id="$(ensure_active_todo_for_user "$user_id")"
    printf '%s\n' "$todo_seed_id" >"$todo_seed_file"

    route_message_id="$(enqueue_route_push "$user_id")"
    echo "$route_message_id" >"$route_message_id_file"

    inject_env_into_xctestrun "$BASE_XCTESTRUN_PATH" "$iteration_xctestrun" "$device_env_json"

    if [ "$DEVICE_E2E_RUN_LIVE_API" -eq 1 ]; then
        rm -rf "$result_bundle_live_api"
        echo "Running device live API integration suite (iteration ${iteration})..."
        xcodebuild test-without-building \
            -xctestrun "$iteration_xctestrun" \
            -destination "$DESTINATION" \
            -resultBundlePath "$result_bundle_live_api" \
            -only-testing:YamadaCoachAppTests/APILiveIntegrationTests \
            CODE_SIGNING_ALLOWED=YES \
            2>&1 | {
                if command -v xcpretty >/dev/null 2>&1; then
                    xcpretty --test
                else
                    cat
                fi
            }
        assert_xcresult_quality "$result_bundle_live_api" "device live API integration (iteration ${iteration})"
    fi

    rm -rf "$result_bundle_apns"
    xcodebuild test-without-building \
        -xctestrun "$iteration_xctestrun" \
        -destination "$DESTINATION" \
        -resultBundlePath "$result_bundle_apns" \
        -only-testing:YamadaCoachAppTests/APNsLiveActivityDeviceE2ETests \
        CODE_SIGNING_ALLOWED=YES \
        2>&1 | {
            if command -v xcpretty >/dev/null 2>&1; then
                xcpretty --test
            else
                cat
            fi
        }

    assert_xcresult_quality "$result_bundle_apns" "device APNs/Live Activity E2E (iteration ${iteration})"

    process_outbox_and_assert "$outbox_result"
done

echo "Device fullstack verification completed successfully."
