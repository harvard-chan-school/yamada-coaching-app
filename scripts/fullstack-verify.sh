#!/usr/bin/env bash
#
# scripts/fullstack-verify.sh
# End-to-end fullstack verification:
#   1) boot backend with isolated env/db
#   2) run backend phase1 smoke + API contract tests
#   3) (optional) run backend stateful fuzz tests
#   4) run iOS live integration tests (APIClient -> real backend)
#
# Options:
#   - FULLSTACK_ITERATIONS (default: 1)
#   - FULLSTACK_STATEFUL (default: 0)
#   - FULLSTACK_STATEFUL_EXAMPLES (default: 15)
#   - FULLSTACK_STATEFUL_STEPS (default: 20)
#   - FULLSTACK_STATEFUL_SEED (default: random)
#   - FULLSTACK_STATEFUL_CRITICAL_COVERAGE (default: 0.95)
#   - FULLSTACK_STATEFUL_TRANSITION_BOOTSTRAP (default: 1)
#   - FULLSTACK_FAULT_PROFILES (default: 1)
#   - FULLSTACK_UI_MATRIX (default: 0)
#   - FULLSTACK_UI_MATRIX_MAX_CASES (default: 12)
#   - FULLSTACK_UI_MATRIX_SEED (default: FULLSTACK_STATEFUL_SEED or 20260220)
#   - FULLSTACK_UI_MATRIX_DRIFT_CHECK (default: 1)
#   - FULLSTACK_LIVE_INCLUDE_MEAL_ANALYSIS (default: 0)
#   - YAMADA_TEST_MEAL_API_URL (optional; defaults to backend URL)
#

set -euo pipefail

APP_DIR="$(cd "$(dirname "$0")/.." && pwd)"
BACKEND_DIR="${YAMADA_BACKEND_DIR:-/Users/odasoya/yamada_coaching_backend}"
CONTRACT_TEST_MANIFEST="${APP_DIR}/scripts/fullstack_backend_contract_tests.txt"
BACKEND_HOST="${YAMADA_BACKEND_HOST:-127.0.0.1}"
BACKEND_PORT="${YAMADA_BACKEND_PORT:-}"
BACKEND_URL=""
MEAL_API_URL="${YAMADA_TEST_MEAL_API_URL:-}"
DERIVED_DATA="${APP_DIR}/DerivedData"
SCHEME="YamadaCoachApp"
PROJECT="${APP_DIR}/YamadaCoachApp.xcodeproj"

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

BACKEND_URL="http://${BACKEND_HOST}:${BACKEND_PORT}"

if ! command -v curl >/dev/null 2>&1; then
    echo "error: curl is required." >&2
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

if command -v lsof >/dev/null 2>&1 && lsof -iTCP:"$BACKEND_PORT" -sTCP:LISTEN >/dev/null 2>&1; then
    echo "error: backend port ${BACKEND_PORT} is already in use." >&2
    echo "hint: set YAMADA_BACKEND_PORT to a free port, or stop the existing process." >&2
    exit 1
fi

TMP_DIR="$(mktemp -d "${APP_DIR}/.fullstack_tmp.XXXXXX")"
BACKEND_LOG="${TMP_DIR}/backend.log"
ARTIFACT_DIR="${TMP_DIR}/artifacts"
BACKEND_DB_PATH="${TMP_DIR}/fullstack.sqlite"
CONTRACT_JUNIT_XML="${ARTIFACT_DIR}/backend-contract.junit.xml"
STATEFUL_JUNIT_XML="${ARTIFACT_DIR}/stateful-fuzz.junit.xml"
FAULT_XCRESULT="${ARTIFACT_DIR}/ios-fault-profiles.xcresult"
UI_SMOKE_XCRESULT="${ARTIFACT_DIR}/ios-ui-smoke.xcresult"
UI_MATRIX_ARTIFACT_DIR="${ARTIFACT_DIR}/ui-matrix"
LIVE_TEST_CONFIG_PATH="${YAMADA_LIVE_TEST_CONFIG_PATH:-${TMP_DIR}/live_api_test_config.json}"
BACKEND_PID=""
SIMULATOR_UDID=""
TEST_DEFAULTS_DOMAINS=("com.yamadacoach.app" "com.yamadacoach.app.tests")
mkdir -p "$ARTIFACT_DIR"

run_command_with_timeout() {
    local timeout_seconds="$1"
    shift
    "$BACKEND_PYTHON" - "$timeout_seconds" "$@" <<'PY'
import subprocess
import sys

timeout = float(sys.argv[1])
command = sys.argv[2:]
if not command:
    sys.exit(2)

try:
    completed = subprocess.run(command, check=False, timeout=timeout)
except subprocess.TimeoutExpired:
    sys.exit(124)

sys.exit(completed.returncode)
PY
}

simctl_defaults_delete() {
    local udid="$1"
    local domain="$2"
    local key="$3"

    if run_command_with_timeout 8 xcrun simctl spawn "$udid" defaults delete "$domain" "$key" >/dev/null 2>&1; then
        return 0
    fi

    local exit_code="$?"
    if [ "$exit_code" -eq 124 ]; then
        echo "warning: simctl defaults delete timed out for ${domain}/${key}; continuing." >&2
    fi
    return "$exit_code"
}

simctl_defaults_write() {
    local udid="$1"
    local domain="$2"
    local key="$3"
    local value="$4"

    if run_command_with_timeout 8 xcrun simctl spawn "$udid" defaults write "$domain" "$key" -string "$value" >/dev/null 2>&1; then
        return 0
    fi

    local exit_code="$?"
    if [ "$exit_code" -eq 124 ]; then
        echo "warning: simctl defaults write timed out for ${domain}/${key}; continuing with env/config fallback." >&2
    fi
    return "$exit_code"
}

clear_live_test_defaults_for_udid() {
    local udid="$1"
    if [ -z "$udid" ]; then
        return
    fi

    local domain
    for domain in "${TEST_DEFAULTS_DOMAINS[@]}"; do
        simctl_defaults_delete "$udid" "$domain" YAMADA_LIVE_API_TESTS >/dev/null 2>&1 || true
        simctl_defaults_delete "$udid" "$domain" YAMADA_TEST_BACKEND_URL >/dev/null 2>&1 || true
        simctl_defaults_delete "$udid" "$domain" YAMADA_TEST_AUTH_SECRET >/dev/null 2>&1 || true
        simctl_defaults_delete "$udid" "$domain" YAMADA_TEST_USER_ID >/dev/null 2>&1 || true
        simctl_defaults_delete "$udid" "$domain" YAMADA_TEST_MEAL_API_URL >/dev/null 2>&1 || true
        simctl_defaults_delete "$udid" "$domain" YAMADA_LIVE_INCLUDE_MEAL_ANALYSIS >/dev/null 2>&1 || true
    done
}

clear_live_test_defaults_for_booted_simulators() {
    local booted_udids
    booted_udids="$(xcrun simctl list devices booted -j 2>/dev/null \
        | /usr/bin/python3 -c "
import json, sys
data = json.load(sys.stdin)
for devices in data.get('devices', {}).values():
    for device in devices:
        if device.get('state') == 'Booted' and 'iPhone' in device.get('name', ''):
            print(device.get('udid', ''))
" 2>/dev/null || true)"

    while IFS= read -r udid; do
        clear_live_test_defaults_for_udid "$udid"
    done <<<"$booted_udids"
}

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
        echo "Live test config: $LIVE_TEST_CONFIG_PATH"
        echo "Artifacts dir: $ARTIFACT_DIR"
    else
        rm -f "$LIVE_TEST_CONFIG_PATH"
        rm -rf "$TMP_DIR"
    fi

    if [ -n "$SIMULATOR_UDID" ]; then
        clear_live_test_defaults_for_udid "$SIMULATOR_UDID"
    fi
    clear_live_test_defaults_for_booted_simulators
}
trap cleanup EXIT

detect_destination() {
    if [ -n "${XCODE_TEST_DESTINATION:-}" ]; then
        echo "$XCODE_TEST_DESTINATION"
        return
    fi

    local booted
    booted="$(
        xcrun simctl list devices booted -j 2>/dev/null \
        | /usr/bin/python3 -c "
import json, sys
payload = json.load(sys.stdin)
for devices in payload.get('devices', {}).values():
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
        | /usr/bin/python3 -c "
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

wait_for_backend() {
    local max_attempts=60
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
    local enforce_no_skips="$3"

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
        echo "error: ${lane_name} contains zero passing tests (unexpected configuration)." >&2
        exit 1
    fi

    if [ "${enforce_no_skips}" -eq 1 ] && [ "${skipped}" -gt 0 ]; then
        echo "error: ${lane_name} contains skipped tests (false-green prevention)." >&2
        exit 1
    fi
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

AUTH_SECRET="${YAMADA_TEST_AUTH_SECRET:-fullstack-auth-secret-2026}"
TEST_USER_ID="${YAMADA_TEST_USER_ID:-ios_fullstack}"
FULLSTACK_ITERATIONS="${FULLSTACK_ITERATIONS:-1}"
FULLSTACK_STATEFUL="${FULLSTACK_STATEFUL:-0}"
FULLSTACK_STATEFUL_EXAMPLES="${FULLSTACK_STATEFUL_EXAMPLES:-15}"
FULLSTACK_STATEFUL_STEPS="${FULLSTACK_STATEFUL_STEPS:-20}"
FULLSTACK_STATEFUL_SEED="${FULLSTACK_STATEFUL_SEED:-}"
FULLSTACK_STATEFUL_CRITICAL_COVERAGE="${FULLSTACK_STATEFUL_CRITICAL_COVERAGE:-0.95}"
FULLSTACK_STATEFUL_TRANSITION_BOOTSTRAP="${FULLSTACK_STATEFUL_TRANSITION_BOOTSTRAP:-1}"
FULLSTACK_FAULT_PROFILES="${FULLSTACK_FAULT_PROFILES:-1}"
FULLSTACK_ALLOW_LIVE_SKIPS="${FULLSTACK_ALLOW_LIVE_SKIPS:-0}"
FULLSTACK_UI_SMOKE="${FULLSTACK_UI_SMOKE:-1}"
FULLSTACK_UI_MATRIX="${FULLSTACK_UI_MATRIX:-0}"
FULLSTACK_UI_MATRIX_MAX_CASES="${FULLSTACK_UI_MATRIX_MAX_CASES:-12}"
FULLSTACK_UI_MATRIX_SEED="${FULLSTACK_UI_MATRIX_SEED:-${FULLSTACK_STATEFUL_SEED:-20260220}}"
FULLSTACK_UI_MATRIX_DRIFT_CHECK="${FULLSTACK_UI_MATRIX_DRIFT_CHECK:-1}"
FULLSTACK_LIVE_INCLUDE_MEAL_ANALYSIS="${FULLSTACK_LIVE_INCLUDE_MEAL_ANALYSIS:-0}"

if ! [[ "$FULLSTACK_ITERATIONS" =~ ^[1-9][0-9]*$ ]]; then
    echo "error: FULLSTACK_ITERATIONS must be a positive integer." >&2
    exit 1
fi

if ! [[ "$FULLSTACK_STATEFUL_EXAMPLES" =~ ^[1-9][0-9]*$ ]]; then
    echo "error: FULLSTACK_STATEFUL_EXAMPLES must be a positive integer." >&2
    exit 1
fi

if ! [[ "$FULLSTACK_STATEFUL_STEPS" =~ ^[1-9][0-9]*$ ]]; then
    echo "error: FULLSTACK_STATEFUL_STEPS must be a positive integer." >&2
    exit 1
fi

if ! [[ "$FULLSTACK_UI_MATRIX_MAX_CASES" =~ ^[0-9]+$ ]]; then
    echo "error: FULLSTACK_UI_MATRIX_MAX_CASES must be an integer >= 0." >&2
    exit 1
fi

FULLSTACK_FAULT_PROFILES_ENABLED=0
case "$(echo "$FULLSTACK_FAULT_PROFILES" | tr '[:upper:]' '[:lower:]')" in
    1|true|yes|on)
        FULLSTACK_FAULT_PROFILES_ENABLED=1
        ;;
    0|false|no|off)
        FULLSTACK_FAULT_PROFILES_ENABLED=0
        ;;
    *)
        echo "error: FULLSTACK_FAULT_PROFILES must be one of 0/1/true/false/yes/no/on/off." >&2
        exit 1
        ;;
esac

FULLSTACK_STATEFUL_ENABLED=0
case "$(echo "$FULLSTACK_STATEFUL" | tr '[:upper:]' '[:lower:]')" in
    1|true|yes|on)
        FULLSTACK_STATEFUL_ENABLED=1
        ;;
    0|false|no|off)
        FULLSTACK_STATEFUL_ENABLED=0
        ;;
    *)
        echo "error: FULLSTACK_STATEFUL must be one of 0/1/true/false/yes/no/on/off." >&2
        exit 1
        ;;
esac

if ! [[ "$FULLSTACK_STATEFUL_CRITICAL_COVERAGE" =~ ^(0(\.[0-9]+)?|1(\.0+)?)$ ]]; then
    echo "error: FULLSTACK_STATEFUL_CRITICAL_COVERAGE must be between 0 and 1." >&2
    exit 1
fi

FULLSTACK_UI_SMOKE_ENABLED=0
case "$(echo "$FULLSTACK_UI_SMOKE" | tr '[:upper:]' '[:lower:]')" in
    1|true|yes|on)
        FULLSTACK_UI_SMOKE_ENABLED=1
        ;;
    0|false|no|off)
        FULLSTACK_UI_SMOKE_ENABLED=0
        ;;
    *)
        echo "error: FULLSTACK_UI_SMOKE must be one of 0/1/true/false/yes/no/on/off." >&2
        exit 1
        ;;
esac

FULLSTACK_UI_MATRIX_ENABLED=0
case "$(echo "$FULLSTACK_UI_MATRIX" | tr '[:upper:]' '[:lower:]')" in
    1|true|yes|on)
        FULLSTACK_UI_MATRIX_ENABLED=1
        ;;
    0|false|no|off)
        FULLSTACK_UI_MATRIX_ENABLED=0
        ;;
    *)
        echo "error: FULLSTACK_UI_MATRIX must be one of 0/1/true/false/yes/no/on/off." >&2
        exit 1
        ;;
esac

FULLSTACK_UI_MATRIX_DRIFT_CHECK_ENABLED=0
case "$(echo "$FULLSTACK_UI_MATRIX_DRIFT_CHECK" | tr '[:upper:]' '[:lower:]')" in
    1|true|yes|on)
        FULLSTACK_UI_MATRIX_DRIFT_CHECK_ENABLED=1
        ;;
    0|false|no|off)
        FULLSTACK_UI_MATRIX_DRIFT_CHECK_ENABLED=0
        ;;
    *)
        echo "error: FULLSTACK_UI_MATRIX_DRIFT_CHECK must be one of 0/1/true/false/yes/no/on/off." >&2
        exit 1
        ;;
esac

FULLSTACK_LIVE_INCLUDE_MEAL_ANALYSIS_ENABLED=0
case "$(echo "$FULLSTACK_LIVE_INCLUDE_MEAL_ANALYSIS" | tr '[:upper:]' '[:lower:]')" in
    1|true|yes|on)
        FULLSTACK_LIVE_INCLUDE_MEAL_ANALYSIS_ENABLED=1
        ;;
    0|false|no|off)
        FULLSTACK_LIVE_INCLUDE_MEAL_ANALYSIS_ENABLED=0
        ;;
    *)
        echo "error: FULLSTACK_LIVE_INCLUDE_MEAL_ANALYSIS must be one of 0/1/true/false/yes/no/on/off." >&2
        exit 1
        ;;
esac

ALLOW_LIVE_SKIPS=0
case "$(echo "$FULLSTACK_ALLOW_LIVE_SKIPS" | tr '[:upper:]' '[:lower:]')" in
    1|true|yes|on)
        ALLOW_LIVE_SKIPS=1
        ;;
    0|false|no|off)
        ALLOW_LIVE_SKIPS=0
        ;;
    *)
        echo "error: FULLSTACK_ALLOW_LIVE_SKIPS must be one of 0/1/true/false/yes/no/on/off." >&2
        exit 1
        ;;
esac

if [ -z "${MEAL_API_URL:-}" ]; then
    MEAL_API_URL="$BACKEND_URL"
fi

METADATA_FILE="${ARTIFACT_DIR}/fullstack-metadata.env"
cat >"$METADATA_FILE" <<EOF
BACKEND_DIR=${BACKEND_DIR}
BACKEND_URL=${BACKEND_URL}
MEAL_API_URL=${MEAL_API_URL}
FULLSTACK_ITERATIONS=${FULLSTACK_ITERATIONS}
FULLSTACK_STATEFUL=${FULLSTACK_STATEFUL}
FULLSTACK_STATEFUL_EXAMPLES=${FULLSTACK_STATEFUL_EXAMPLES}
FULLSTACK_STATEFUL_STEPS=${FULLSTACK_STATEFUL_STEPS}
FULLSTACK_STATEFUL_SEED=${FULLSTACK_STATEFUL_SEED}
FULLSTACK_STATEFUL_CRITICAL_COVERAGE=${FULLSTACK_STATEFUL_CRITICAL_COVERAGE}
FULLSTACK_STATEFUL_TRANSITION_BOOTSTRAP=${FULLSTACK_STATEFUL_TRANSITION_BOOTSTRAP}
FULLSTACK_FAULT_PROFILES=${FULLSTACK_FAULT_PROFILES}
FULLSTACK_UI_MATRIX=${FULLSTACK_UI_MATRIX}
FULLSTACK_UI_MATRIX_MAX_CASES=${FULLSTACK_UI_MATRIX_MAX_CASES}
FULLSTACK_UI_MATRIX_SEED=${FULLSTACK_UI_MATRIX_SEED}
FULLSTACK_UI_MATRIX_DRIFT_CHECK=${FULLSTACK_UI_MATRIX_DRIFT_CHECK}
FULLSTACK_LIVE_INCLUDE_MEAL_ANALYSIS=${FULLSTACK_LIVE_INCLUDE_MEAL_ANALYSIS_ENABLED}
EOF

REPRO_FILE="${ARTIFACT_DIR}/repro-command.sh"
cat >"$REPRO_FILE" <<EOF
#!/usr/bin/env bash
cd "$APP_DIR"
FULLSTACK_KEEP_TMP=1 \\
FULLSTACK_ITERATIONS=${FULLSTACK_ITERATIONS} \\
FULLSTACK_STATEFUL=${FULLSTACK_STATEFUL} \\
FULLSTACK_STATEFUL_EXAMPLES=${FULLSTACK_STATEFUL_EXAMPLES} \\
FULLSTACK_STATEFUL_STEPS=${FULLSTACK_STATEFUL_STEPS} \\
FULLSTACK_STATEFUL_SEED="${FULLSTACK_STATEFUL_SEED}" \\
FULLSTACK_STATEFUL_CRITICAL_COVERAGE=${FULLSTACK_STATEFUL_CRITICAL_COVERAGE} \\
FULLSTACK_STATEFUL_TRANSITION_BOOTSTRAP=${FULLSTACK_STATEFUL_TRANSITION_BOOTSTRAP} \\
FULLSTACK_FAULT_PROFILES=${FULLSTACK_FAULT_PROFILES} \\
FULLSTACK_UI_MATRIX=${FULLSTACK_UI_MATRIX} \\
FULLSTACK_UI_MATRIX_MAX_CASES=${FULLSTACK_UI_MATRIX_MAX_CASES} \\
FULLSTACK_UI_MATRIX_SEED="${FULLSTACK_UI_MATRIX_SEED}" \\
FULLSTACK_UI_MATRIX_DRIFT_CHECK=${FULLSTACK_UI_MATRIX_DRIFT_CHECK} \\
FULLSTACK_LIVE_INCLUDE_MEAL_ANALYSIS=${FULLSTACK_LIVE_INCLUDE_MEAL_ANALYSIS_ENABLED} \\
YAMADA_BACKEND_DIR="$BACKEND_DIR" \\
YAMADA_BACKEND_HOST="$BACKEND_HOST" \\
YAMADA_BACKEND_PORT="$BACKEND_PORT" \\
YAMADA_TEST_MEAL_API_URL="$MEAL_API_URL" \\
./scripts/fullstack-verify.sh
EOF
chmod +x "$REPRO_FILE"

if [ "$FULLSTACK_UI_MATRIX_DRIFT_CHECK_ENABLED" -eq 1 ]; then
    echo "Checking UI matrix drift..."
    (
        cd "$APP_DIR"
        "$BACKEND_PYTHON" ./scripts/generate_ui_pairwise_matrix.py \
            --dimensions ./Tests/matrix/ui_state_dimensions.json \
            --out "${ARTIFACT_DIR}/ui_state_matrix.generated.json" \
            --check-committed ./Tests/matrix/ui_state_matrix.json
    )
fi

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
    "$BACKEND_PYTHON" -m uvicorn app.main:app --host "$BACKEND_HOST" --port "$BACKEND_PORT" \
        >"$BACKEND_LOG" 2>&1
) &
BACKEND_PID="$!"

wait_for_backend_status=0
wait_for_backend || wait_for_backend_status=$?
if [ "$wait_for_backend_status" -ne 0 ]; then
    if [ "$wait_for_backend_status" -eq 2 ]; then
        echo "error: backend process exited before health check completed." >&2
    else
        echo "error: backend did not become healthy in time." >&2
    fi
    echo "backend log:" >&2
    tail -n 120 "$BACKEND_LOG" >&2 || true
    exit 1
fi

echo "Backend healthy. Running backend contract tests..."
(
    cd "$BACKEND_DIR"
    echo "Running backend phase1 smoke..."
    "$BACKEND_PYTHON" scripts/phase1_smoke.py
    load_backend_contract_tests
    "$BACKEND_PYTHON" -m pytest -q \
        --junitxml "$CONTRACT_JUNIT_XML" \
        "${BACKEND_CONTRACT_TESTS[@]}"
)

if [ "$FULLSTACK_STATEFUL_ENABLED" -eq 1 ]; then
    echo "Running backend stateful fuzz tests..."
    (
        cd "$BACKEND_DIR"
        if ! "$BACKEND_PYTHON" -c "import hypothesis, pytest, requests" >/dev/null 2>&1; then
            "$BACKEND_PYTHON" -m pip install -q -r requirements-test.txt
        fi
        export PYTHON_BIN="$BACKEND_PYTHON"
        export STATEFUL_FUZZ_ENABLED=1
        export STATEFUL_BACKEND_URL="$BACKEND_URL"
        export STATEFUL_AUTH_SECRET="$AUTH_SECRET"
        export STATEFUL_FUZZ_EXAMPLES="$FULLSTACK_STATEFUL_EXAMPLES"
        export STATEFUL_FUZZ_STEPS="$FULLSTACK_STATEFUL_STEPS"
        export STATEFUL_FUZZ_SEED="$FULLSTACK_STATEFUL_SEED"
        export STATEFUL_CRITICAL_TRANSITION_MIN_COVERAGE="$FULLSTACK_STATEFUL_CRITICAL_COVERAGE"
        export STATEFUL_TRANSITION_BOOTSTRAP="$FULLSTACK_STATEFUL_TRANSITION_BOOTSTRAP"
        export STATEFUL_FUZZ_JUNIT_XML="$STATEFUL_JUNIT_XML"
        ./scripts/run_stateful_fuzz.sh
    )
fi

DESTINATION="$(detect_destination)"
SIMULATOR_UDID="$(echo "$DESTINATION" | sed -n 's/.*id=\([^,]*\).*/\1/p')"
echo "Running iOS live integration tests on: $DESTINATION"

ensure_active_todo_for_user() {
    local user_id="$1"
    (
        cd "$BACKEND_DIR"
        export DATABASE_URL="sqlite:///${BACKEND_DB_PATH}"
        export FULLSTACK_E2E_USER_ID="$user_id"
        "$BACKEND_PYTHON" - <<'PY'
from datetime import date
import os
from uuid import uuid4

from core.db import configure_engine, init_db, session_scope
from db import models
from services.state_store import get_or_create_plan_state, list_active_todos

db_url = os.environ["DATABASE_URL"]
user_id = os.environ["FULLSTACK_E2E_USER_ID"]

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
            title="Fullstack E2E Todo",
            instruction="Complete one healthy action today.",
        )
        session.add(todo)
        session.flush()

    plan = get_or_create_plan_state(session, user_id, today)
    if not plan.active_primary_todo_instance_id:
        plan.active_primary_todo_instance_id = todo.todo_instance_id
        plan.updated_by = "fullstack_e2e_seed"
        plan.last_update_reason = "fullstack_e2e_seed"
    session.flush()
PY
    )
}

run_ios_fault_profile_tests() {
    local result_bundle="$FAULT_XCRESULT"
    (
        cd "$APP_DIR"
        rm -rf "$result_bundle"
        xcodebuild test \
            -project "$PROJECT" \
            -scheme "$SCHEME" \
            -destination "$DESTINATION" \
            -derivedDataPath "$DERIVED_DATA" \
            -resultBundlePath "$result_bundle" \
            -only-testing:YamadaCoachAppTests/APIFaultProfileTests \
            CODE_SIGNING_ALLOWED=NO \
            2>&1 | {
                if command -v xcpretty >/dev/null 2>&1; then
                    xcpretty --test
                else
                    cat
                fi
            }
    )
    assert_xcresult_quality "$result_bundle" "iOS fault profile tests" 1
}

run_ios_live_tests() {
    local iteration="$1"
    local iter_user_id="${TEST_USER_ID}_it${iteration}"
    local result_bundle="${ARTIFACT_DIR}/ios-live-it${iteration}.xcresult"
    local simctl_defaults_write_failed=0

    (
        cd "$APP_DIR"
        ensure_active_todo_for_user "$iter_user_id"

        cat >"$LIVE_TEST_CONFIG_PATH" <<EOF
{"YAMADA_LIVE_API_TESTS":"1","YAMADA_TEST_BACKEND_URL":"$BACKEND_URL","YAMADA_TEST_AUTH_SECRET":"$AUTH_SECRET","YAMADA_TEST_USER_ID":"$iter_user_id","YAMADA_TEST_MEAL_API_URL":"$MEAL_API_URL","YAMADA_LIVE_INCLUDE_MEAL_ANALYSIS":"$FULLSTACK_LIVE_INCLUDE_MEAL_ANALYSIS_ENABLED"}
EOF
        chmod 600 "$LIVE_TEST_CONFIG_PATH"

        if [ -n "$SIMULATOR_UDID" ]; then
            xcrun simctl bootstatus "$SIMULATOR_UDID" -b >/dev/null 2>&1 || true
            local domain
            for domain in "${TEST_DEFAULTS_DOMAINS[@]}"; do
                simctl_defaults_write "$SIMULATOR_UDID" "$domain" YAMADA_LIVE_API_TESTS "1" || simctl_defaults_write_failed=1
                simctl_defaults_write "$SIMULATOR_UDID" "$domain" YAMADA_TEST_BACKEND_URL "$BACKEND_URL" || simctl_defaults_write_failed=1
                simctl_defaults_write "$SIMULATOR_UDID" "$domain" YAMADA_TEST_AUTH_SECRET "$AUTH_SECRET" || simctl_defaults_write_failed=1
                simctl_defaults_write "$SIMULATOR_UDID" "$domain" YAMADA_TEST_USER_ID "$iter_user_id" || simctl_defaults_write_failed=1
                simctl_defaults_write "$SIMULATOR_UDID" "$domain" YAMADA_TEST_MEAL_API_URL "$MEAL_API_URL" || simctl_defaults_write_failed=1
                simctl_defaults_write "$SIMULATOR_UDID" "$domain" YAMADA_LIVE_INCLUDE_MEAL_ANALYSIS "$FULLSTACK_LIVE_INCLUDE_MEAL_ANALYSIS_ENABLED" || simctl_defaults_write_failed=1
            done
        fi

        if [ "$simctl_defaults_write_failed" -eq 1 ]; then
            echo "warning: simulator defaults priming had failures; continuing with env/config fallback." >&2
        fi

        export YAMADA_LIVE_API_TESTS=1
        export YAMADA_TEST_BACKEND_URL="$BACKEND_URL"
        export YAMADA_TEST_AUTH_SECRET="$AUTH_SECRET"
        export YAMADA_TEST_USER_ID="$iter_user_id"
        export YAMADA_TEST_MEAL_API_URL="$MEAL_API_URL"
        export YAMADA_LIVE_INCLUDE_MEAL_ANALYSIS="$FULLSTACK_LIVE_INCLUDE_MEAL_ANALYSIS_ENABLED"
        export YAMADA_LIVE_TEST_CONFIG_PATH="$LIVE_TEST_CONFIG_PATH"
        # Propagate vars into simulator-hosted test process.
        export SIMCTL_CHILD_YAMADA_LIVE_API_TESTS=1
        export SIMCTL_CHILD_YAMADA_TEST_BACKEND_URL="$BACKEND_URL"
        export SIMCTL_CHILD_YAMADA_TEST_AUTH_SECRET="$AUTH_SECRET"
        export SIMCTL_CHILD_YAMADA_TEST_USER_ID="$iter_user_id"
        export SIMCTL_CHILD_YAMADA_TEST_MEAL_API_URL="$MEAL_API_URL"
        export SIMCTL_CHILD_YAMADA_LIVE_INCLUDE_MEAL_ANALYSIS="$FULLSTACK_LIVE_INCLUDE_MEAL_ANALYSIS_ENABLED"
        export SIMCTL_CHILD_YAMADA_LIVE_TEST_CONFIG_PATH="$LIVE_TEST_CONFIG_PATH"

        rm -rf "$result_bundle"
        xcodebuild test \
            -project "$PROJECT" \
            -scheme "$SCHEME" \
            -destination "$DESTINATION" \
            -derivedDataPath "$DERIVED_DATA" \
            -resultBundlePath "$result_bundle" \
            -only-testing:YamadaCoachAppTests/APILiveIntegrationTests \
            CODE_SIGNING_ALLOWED=NO \
            2>&1 | {
                if command -v xcpretty >/dev/null 2>&1; then
                    xcpretty --test
                else
                    cat
                fi
            }
    )

    local enforce_no_skips=1
    if [ "$ALLOW_LIVE_SKIPS" -eq 1 ]; then
        enforce_no_skips=0
    fi
    assert_xcresult_quality "$result_bundle" "iOS live integration tests (iteration ${iteration})" "$enforce_no_skips"
}

is_transient_ui_smoke_failure() {
    local log_path="$1"
    grep -Eq \
        'com\.yamadacoach\.app\.uitests\.xctrunner|FBSOpenApplication(Service|Error)Domain|Application info provider \(FBSApplicationLibrary\) returned nil|Simulator device failed to launch' \
        "$log_path"
}

prepare_simulator_for_ui_smoke_retry() {
    if [ -z "$SIMULATOR_UDID" ]; then
        return
    fi
    xcrun simctl terminate "$SIMULATOR_UDID" "$BUNDLE_ID" >/dev/null 2>&1 || true
    xcrun simctl shutdown "$SIMULATOR_UDID" >/dev/null 2>&1 || true
    xcrun simctl boot "$SIMULATOR_UDID" >/dev/null 2>&1 || true
    xcrun simctl bootstatus "$SIMULATOR_UDID" -b >/dev/null 2>&1 || true
}

run_ios_ui_smoke_tests() {
    local result_bundle="$UI_SMOKE_XCRESULT"
    local log_path status attempt
    for attempt in 1 2; do
        log_path="${ARTIFACT_DIR}/ios-ui-smoke-attempt${attempt}.log"
        (
            cd "$APP_DIR"
            rm -rf "$result_bundle"
            set +e
            xcodebuild test \
                -project "$PROJECT" \
                -scheme "$SCHEME" \
                -destination "$DESTINATION" \
                -derivedDataPath "$DERIVED_DATA" \
                -resultBundlePath "$result_bundle" \
                -only-testing:YamadaCoachAppUITests \
                CODE_SIGNING_ALLOWED=NO \
                2>&1 | tee "$log_path" | {
                    if command -v xcpretty >/dev/null 2>&1; then
                        xcpretty --test
                    else
                        cat
                    fi
                }
            local xcodebuild_status="${PIPESTATUS[0]}"
            set -e
            exit "$xcodebuild_status"
        )
        status=$?
        if [ "$status" -eq 0 ]; then
            assert_xcresult_quality "$result_bundle" "iOS UI smoke tests" 1
            return 0
        fi

        if [ "$attempt" -eq 1 ] && is_transient_ui_smoke_failure "$log_path"; then
            echo "warning: transient UI smoke launch failure detected; rebooting simulator and retrying once." >&2
            prepare_simulator_for_ui_smoke_retry
            continue
        fi
        return "$status"
    done

    assert_xcresult_quality "$result_bundle" "iOS UI smoke tests" 1
}

run_ios_ui_matrix_tests() {
    (
        cd "$APP_DIR"
        rm -rf "$UI_MATRIX_ARTIFACT_DIR"
        mkdir -p "$UI_MATRIX_ARTIFACT_DIR"
        UI_MATRIX_DESTINATION="$DESTINATION" \
            UI_MATRIX_DERIVED_DATA="$DERIVED_DATA" \
            UI_MATRIX_PROJECT="$PROJECT" \
            UI_MATRIX_SCHEME="$SCHEME" \
            UI_MATRIX_SEED="$FULLSTACK_UI_MATRIX_SEED" \
            UI_MATRIX_MAX_CASES="$FULLSTACK_UI_MATRIX_MAX_CASES" \
            UI_MATRIX_ARTIFACT_DIR="$UI_MATRIX_ARTIFACT_DIR" \
            UI_MATRIX_ENFORCE_NO_SKIPS=1 \
            ./scripts/ui-matrix-verify.sh
    )
}

if [ "$FULLSTACK_FAULT_PROFILES_ENABLED" -eq 1 ]; then
    echo "Running iOS fault profile tests (timeout/5xx/slow/retry-storm)..."
    run_ios_fault_profile_tests
fi

for ((iteration = 1; iteration <= FULLSTACK_ITERATIONS; iteration++)); do
    echo "Running live integration iteration ${iteration}/${FULLSTACK_ITERATIONS} ..."
    run_ios_live_tests "$iteration"
done

if [ "$FULLSTACK_UI_SMOKE_ENABLED" -eq 1 ]; then
    echo "Running iOS UI smoke tests (XCUITest)..."
    run_ios_ui_smoke_tests
fi

if [ "$FULLSTACK_UI_MATRIX_ENABLED" -eq 1 ]; then
    echo "Running iOS UI matrix tests (pairwise XCUITest)..."
    run_ios_ui_matrix_tests
fi

echo "Fullstack verification completed successfully."
