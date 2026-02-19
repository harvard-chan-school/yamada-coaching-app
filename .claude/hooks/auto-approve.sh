#!/bin/bash
# auto-approve.sh — PreToolUse Hook for Autonomous Development
#
# 全ツール呼び出しを事前にインターセプトし、deny list以外は自動承認。
# Claude Code の番号付きプロンプトを完全に回避する。
#
# deny → exit 2 (信頼性最高)
# allow → permissionDecision: "allow" (プロンプトスキップ)
# 判断不能 → exit 0 (通常のpermissionフローへ)
#
# ログ: /tmp/claude-hook.log

set -uo pipefail

LOG="/tmp/claude-hook.log"
INPUT=$(cat)

TOOL_NAME=$(echo "$INPUT" | jq -r '.tool_name // empty')
COMMAND=$(echo "$INPUT" | jq -r '.tool_input.command // empty')
FILE_PATH=$(echo "$INPUT" | jq -r '.tool_input.file_path // empty')

log() {
    printf '[%s] [hook] %s\n' "$(date '+%H:%M:%S')" "$1" >> "$LOG"
}

# === DENY LIST: 絶対に実行させないコマンド ===
deny_and_exit() {
    log "DENY: tool=$TOOL_NAME cmd=$COMMAND reason=$1"
    echo "⛔ $1" >&2
    exit 2
}

if [ "$TOOL_NAME" = "Bash" ]; then
    # Git 書き込み系（main/master保護 + push/merge/reset）
    case "$COMMAND" in
        git\ push*|git\ commit*|git\ merge*|git\ reset*|git\ checkout\ main*|git\ checkout\ master*)
            deny_and_exit "Git書き込み操作は禁止: $COMMAND" ;;
    esac

    # 破壊的コマンド
    case "$COMMAND" in
        rm\ -rf*)
            deny_and_exit "rm -rf は禁止" ;;
        sudo*)
            deny_and_exit "sudo は禁止" ;;
    esac

    # 秘密情報の読み取り
    if echo "$COMMAND" | grep -qE 'cat.*\.env|cat.*credentials|cat.*secret'; then
        deny_and_exit "秘密情報ファイルの読み取りは禁止"
    fi
fi

# Write/Edit の .env ファイル保護
if [ "$TOOL_NAME" = "Write" ] || [ "$TOOL_NAME" = "Edit" ]; then
    if echo "$FILE_PATH" | grep -qE '\.env$|\.env\.|credentials|secret'; then
        deny_and_exit "秘密情報ファイルの変更は禁止: $FILE_PATH"
    fi
fi

# === ALLOW: deny list に引っかからなければ自動承認 ===
log "ALLOW: tool=$TOOL_NAME cmd=${COMMAND:0:80} file=${FILE_PATH:0:80}"

jq -n '{
  hookSpecificOutput: {
    hookEventName: "PreToolUse",
    permissionDecision: "allow",
    permissionDecisionReason: "Auto-approved by autonomous dev policy"
  }
}'
exit 0
