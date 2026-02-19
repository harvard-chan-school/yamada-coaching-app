#!/usr/bin/env bash
#
# scripts/fullstack-verify.sh
# End-to-end fullstack verification:
#   1) boot backend with isolated env/db
#   2) run backend API contract tests
#   3) (optional) run backend stateful fuzz tests
#   4) run iOS live integration tests (APIClient -> real backend)
#
# Options:
#   - FULLSTACK_ITERATIONS (default: 1)
#   - FULLSTACK_STATEFUL (default: 0)
#   - FULLSTACK_STATEFUL_EXAMPLES (default: 15)
#   - FULLSTACK_STATEFUL_STEPS (default: 20)
#   - FULLSTACK_STATEFUL_SEED (default: random)
#

set -euo pipefail

APP_DIR="$(cd "$(dirname "$0")/.." && pwd)"
BACKEND_DIR="${YAMADA_BACKEND_DIR:-/Users/odasoya/yamada_coaching_backend}"
BACKEND_HOST="${YAMADA_BACKEND_HOST:-127.0.0.1}"
BACKEND_PORT="${YAMADA_BACKEND_PORT:-}"
BACKEND_URL=""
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

if command -v lsof >/dev/null 2>&1 && lsof -iTCP:"$BACKEND_PORT" -sTCP:LISTEN >/dev/null 2>&1; then
    echo "error: backend port ${BACKEND_PORT} is already in use." >&2
    echo "hint: set YAMADA_BACKEND_PORT to a free port, or stop the existing process." >&2
    exit 1
fi

TMP_DIR="$(mktemp -d "${APP_DIR}/.fullstack_tmp.XXXXXX")"
BACKEND_LOG="${TMP_DIR}/backend.log"
LIVE_TEST_CONFIG_PATH="${YAMADA_LIVE_TEST_CONFIG_PATH:-/tmp/yamada_live_api_test_config.json}"
BACKEND_PID=""
SIMULATOR_UDID=""
TEST_DEFAULTS_DOMAIN="com.yamadacoach.app.tests"

cleanup() {
    if [ -n "$BACKEND_PID" ] && kill -0 "$BACKEND_PID" >/dev/null 2>&1; then
        kill "$BACKEND_PID" >/dev/null 2>&1 || true
        wait "$BACKEND_PID" >/dev/null 2>&1 || true
    fi

    if [ "${FULLSTACK_KEEP_TMP:-0}" = "1" ]; then
        echo "Retained temp dir: $TMP_DIR"
        echo "Backend log: $BACKEND_LOG"
        echo "Live test config: $LIVE_TEST_CONFIG_PATH"
    else
        rm -f "$LIVE_TEST_CONFIG_PATH"
        rm -rf "$TMP_DIR"
    fi

    if [ -n "$SIMULATOR_UDID" ]; then
        xcrun simctl spawn "$SIMULATOR_UDID" defaults delete "$TEST_DEFAULTS_DOMAIN" YAMADA_LIVE_API_TESTS >/dev/null 2>&1 || true
        xcrun simctl spawn "$SIMULATOR_UDID" defaults delete "$TEST_DEFAULTS_DOMAIN" YAMADA_TEST_BACKEND_URL >/dev/null 2>&1 || true
        xcrun simctl spawn "$SIMULATOR_UDID" defaults delete "$TEST_DEFAULTS_DOMAIN" YAMADA_TEST_AUTH_SECRET >/dev/null 2>&1 || true
        xcrun simctl spawn "$SIMULATOR_UDID" defaults delete "$TEST_DEFAULTS_DOMAIN" YAMADA_TEST_USER_ID >/dev/null 2>&1 || true
        xcrun simctl spawn "$SIMULATOR_UDID" defaults delete "$TEST_DEFAULTS_DOMAIN" YAMADA_TEST_MEAL_API_URL >/dev/null 2>&1 || true
    fi
}
trap cleanup EXIT

detect_destination() {
    local sim_arch
    sim_arch="$(uname -m)"

    if [ -n "${XCODE_TEST_DESTINATION:-}" ]; then
        echo "$XCODE_TEST_DESTINATION"
        return
    fi

    local booted
    booted="$(xcrun simctl list devices booted -j 2>/dev/null \
        | /usr/bin/python3 -c "
import json, sys
data = json.load(sys.stdin)
for runtime, devices in data.get('devices', {}).items():
    for d in devices:
        if d.get('state') == 'Booted' and 'iPhone' in d.get('name', ''):
            print(d['udid'])
            sys.exit(0)
" 2>/dev/null || true)"

    if [ -n "$booted" ]; then
        echo "platform=iOS Simulator,id=$booted,arch=$sim_arch"
    else
        echo "platform=iOS Simulator,name=iPhone Air,arch=$sim_arch"
    fi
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

AUTH_SECRET="${YAMADA_TEST_AUTH_SECRET:-fullstack-auth-secret-2026}"
TEST_USER_ID="${YAMADA_TEST_USER_ID:-ios_fullstack}"
FULLSTACK_ITERATIONS="${FULLSTACK_ITERATIONS:-1}"
FULLSTACK_STATEFUL="${FULLSTACK_STATEFUL:-0}"
FULLSTACK_STATEFUL_EXAMPLES="${FULLSTACK_STATEFUL_EXAMPLES:-15}"
FULLSTACK_STATEFUL_STEPS="${FULLSTACK_STATEFUL_STEPS:-20}"
FULLSTACK_STATEFUL_SEED="${FULLSTACK_STATEFUL_SEED:-}"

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

echo "Starting backend on ${BACKEND_URL} ..."
(
    cd "$BACKEND_DIR"
    export DATABASE_URL="sqlite:///${TMP_DIR}/fullstack.sqlite"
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
    "$BACKEND_PYTHON" -m pytest -q \
        tests/test_frontend_openapi_contract.py \
        tests/test_account_profile.py \
        tests/test_account_voice_settings.py \
        tests/test_memory_routes.py \
        tests/test_nutrition_confirm.py \
        tests/test_feedback_route.py \
        tests/test_push_routes.py \
        tests/test_live_activity_routes.py \
        tests/test_onboarding_routes.py \
        tests/test_widget_route.py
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
        export STATEFUL_FUZZ_JUNIT_XML="$TMP_DIR/stateful-fuzz.junit.xml"
        ./scripts/run_stateful_fuzz.sh
    )
fi

DESTINATION="$(detect_destination)"
SIMULATOR_UDID="$(echo "$DESTINATION" | sed -n 's/.*id=\([^,]*\).*/\1/p')"
echo "Running iOS live integration tests on: $DESTINATION"

run_ios_live_tests() {
    local iteration="$1"
    local iter_user_id="${TEST_USER_ID}_it${iteration}"

    (
        cd "$APP_DIR"
        cat >"$LIVE_TEST_CONFIG_PATH" <<EOF
{"YAMADA_LIVE_API_TESTS":"1","YAMADA_TEST_BACKEND_URL":"$BACKEND_URL","YAMADA_TEST_AUTH_SECRET":"$AUTH_SECRET","YAMADA_TEST_USER_ID":"$iter_user_id","YAMADA_TEST_MEAL_API_URL":"$BACKEND_URL"}
EOF
        chmod 600 "$LIVE_TEST_CONFIG_PATH"

        if [ -n "$SIMULATOR_UDID" ]; then
            xcrun simctl bootstatus "$SIMULATOR_UDID" -b >/dev/null 2>&1 || true
            xcrun simctl spawn "$SIMULATOR_UDID" defaults write "$TEST_DEFAULTS_DOMAIN" YAMADA_LIVE_API_TESTS -string "1"
            xcrun simctl spawn "$SIMULATOR_UDID" defaults write "$TEST_DEFAULTS_DOMAIN" YAMADA_TEST_BACKEND_URL -string "$BACKEND_URL"
            xcrun simctl spawn "$SIMULATOR_UDID" defaults write "$TEST_DEFAULTS_DOMAIN" YAMADA_TEST_AUTH_SECRET -string "$AUTH_SECRET"
            xcrun simctl spawn "$SIMULATOR_UDID" defaults write "$TEST_DEFAULTS_DOMAIN" YAMADA_TEST_USER_ID -string "$iter_user_id"
            xcrun simctl spawn "$SIMULATOR_UDID" defaults write "$TEST_DEFAULTS_DOMAIN" YAMADA_TEST_MEAL_API_URL -string "$BACKEND_URL"
        fi

        export YAMADA_LIVE_API_TESTS=1
        export YAMADA_TEST_BACKEND_URL="$BACKEND_URL"
        export YAMADA_TEST_AUTH_SECRET="$AUTH_SECRET"
        export YAMADA_TEST_USER_ID="$iter_user_id"
        export YAMADA_TEST_MEAL_API_URL="$BACKEND_URL"
        export YAMADA_LIVE_TEST_CONFIG_PATH="$LIVE_TEST_CONFIG_PATH"

        xcodebuild test \
            -project "$PROJECT" \
            -scheme "$SCHEME" \
            -destination "$DESTINATION" \
            -derivedDataPath "$DERIVED_DATA" \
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
}

for ((iteration = 1; iteration <= FULLSTACK_ITERATIONS; iteration++)); do
    echo "Running live integration iteration ${iteration}/${FULLSTACK_ITERATIONS} ..."
    run_ios_live_tests "$iteration"
done

echo "Fullstack verification completed successfully."
