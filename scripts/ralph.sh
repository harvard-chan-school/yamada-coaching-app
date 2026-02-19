#!/usr/bin/env bash
# Ralph — headless autonomous loop for yamada_coaching_app
# Usage: ./scripts/ralph.sh [max_tasks] [budget]
set -euo pipefail
cd "$(dirname "$0")/.."

MAX_TASKS=${1:-10}
BUDGET=${2:-50}
PRD="prd.json"
LOG="ralph.log"
PROGRESS="progress.txt"
FAIL_COUNT=0
MAX_FAILS=3
TASK_DONE=0

echo "$(date '+%Y-%m-%d %H:%M:%S') Ralph starting — max $MAX_TASKS tasks, budget \$$BUDGET" | tee -a "$LOG"

for i in $(seq 1 "$MAX_TASKS"); do
  # Pick next incomplete task
  TASK=$(python3 -c "
import json, sys
with open('$PRD') as f: d = json.load(f)
for t in sorted(d['userStories'], key=lambda x: x['priority']):
    if not t['passes']:
        print(json.dumps(t))
        sys.exit(0)
print('DONE')
")

  if [ "$TASK" = "DONE" ]; then
    echo "$(date '+%Y-%m-%d %H:%M:%S') All tasks complete!" | tee -a "$LOG"
    break
  fi

  TASK_ID=$(echo "$TASK" | python3 -c "import json,sys; print(json.load(sys.stdin)['id'])")
  TASK_TITLE=$(echo "$TASK" | python3 -c "import json,sys; print(json.load(sys.stdin)['title'])")
  TASK_DESC=$(echo "$TASK" | python3 -c "import json,sys; t=json.load(sys.stdin); print(t['description'])")
  TASK_AC=$(echo "$TASK" | python3 -c "import json,sys; t=json.load(sys.stdin); print(' / '.join(t['acceptanceCriteria']))")

  echo "" | tee -a "$LOG"
  echo "$(date '+%Y-%m-%d %H:%M:%S') [$i/$MAX_TASKS] Starting $TASK_ID: $TASK_TITLE" | tee -a "$LOG"

  # Build the prompt
  PROMPT="あなたはiOSアプリ yamada_coaching_app の開発者です。

## タスク: $TASK_ID — $TASK_TITLE
$TASK_DESC

## Acceptance Criteria
$TASK_AC

## ルール
1. xcodegen generate を新ファイル追加後に必ず実行
2. ./scripts/build.sh test でビルド+テスト確認
3. progress.txt に学びを追記
4. 既存テストを壊さないこと
5. MVVM + @Observable パターンに従う
6. テストでは MockData / Protocol-based DI を使う

## 現在の progress.txt の内容:
$(cat progress.txt 2>/dev/null || echo '(empty)')

実装してください。"

  # Run claude headless
  set +e
  OUTPUT=$(claude -p "$PROMPT" \
    --output-format text \
    -d /Users/odasoya/yamada_coaching_app \
    --budget "$BUDGET" \
    --allowedTools "Read,Write,Edit,Bash,Glob,Grep" \
    2>&1)
  EXIT_CODE=$?
  set -e

  echo "$OUTPUT" >> "$LOG"

  # Check if build+test passed (Stop hook runs automatically)
  # Verify by running build ourselves
  set +e
  xcodegen generate > /dev/null 2>&1
  BUILD_OUT=$(./scripts/build.sh test 2>&1 | tail -30)
  BUILD_EXIT=$?
  set -e

  if [ $BUILD_EXIT -eq 0 ] && echo "$BUILD_OUT" | grep -q "Test Suite.*passed"; then
    echo "$(date '+%Y-%m-%d %H:%M:%S') ✅ $TASK_ID PASSED" | tee -a "$LOG"
    FAIL_COUNT=0
    TASK_DONE=$((TASK_DONE + 1))

    # Mark task as passed in prd.json
    python3 -c "
import json
with open('$PRD') as f: d = json.load(f)
for t in d['userStories']:
    if t['id'] == '$TASK_ID':
        t['passes'] = True
        break
with open('$PRD', 'w') as f: json.dump(d, f, indent=2, ensure_ascii=False)
print('Updated $PRD: $TASK_ID → passes=true')
"
    # macOS notification
    osascript -e "display notification \"✅ $TASK_ID: $TASK_TITLE 完了\" with title \"Ralph\" sound name \"Glass\"" 2>/dev/null || true
  else
    FAIL_COUNT=$((FAIL_COUNT + 1))
    echo "$(date '+%Y-%m-%d %H:%M:%S') ❌ $TASK_ID FAILED (streak: $FAIL_COUNT)" | tee -a "$LOG"
    echo "$BUILD_OUT" >> "$LOG"

    osascript -e "display notification \"❌ $TASK_ID 失敗 ($FAIL_COUNT/$MAX_FAILS)\" with title \"Ralph\" sound name \"Basso\"" 2>/dev/null || true

    if [ $FAIL_COUNT -ge $MAX_FAILS ]; then
      echo "$(date '+%Y-%m-%d %H:%M:%S') 🛑 Circuit breaker: $MAX_FAILS consecutive failures. Stopping." | tee -a "$LOG"
      osascript -e "display notification \"🛑 Ralph停止: ${MAX_FAILS}回連続失敗\" with title \"Ralph\" sound name \"Sosumi\"" 2>/dev/null || true
      break
    fi
  fi
done

echo "" | tee -a "$LOG"
echo "$(date '+%Y-%m-%d %H:%M:%S') Ralph finished — $TASK_DONE tasks completed" | tee -a "$LOG"
