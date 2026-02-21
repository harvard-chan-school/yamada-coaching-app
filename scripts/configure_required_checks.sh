#!/usr/bin/env bash
set -euo pipefail

REPO="${1:-$(gh repo view --json nameWithOwner --jq .nameWithOwner)}"
BRANCH="${2:-main}"

if [[ "$REPO" != */* ]]; then
  echo "[required-checks] invalid repo format: $REPO (expected OWNER/REPO)" >&2
  exit 1
fi

OWNER="${REPO%%/*}"
NAME="${REPO#*/}"

if [[ -n "${REQUIRED_CHECKS:-}" ]]; then
  IFS=',' read -r -a CHECKS <<<"$REQUIRED_CHECKS"
else
  CHECKS=(
    "fullstack-verify-fast"
    "fullstack-verify-deep"
    "device-readiness"
  )
fi

if [[ "${#CHECKS[@]}" -eq 0 ]]; then
  echo "[required-checks] no checks configured" >&2
  exit 1
fi

if ! command -v gh >/dev/null 2>&1; then
  echo "[required-checks] gh CLI not found" >&2
  exit 1
fi

if ! command -v jq >/dev/null 2>&1; then
  echo "[required-checks] jq not found" >&2
  exit 1
fi

if ! gh auth status -h github.com >/dev/null 2>&1; then
  echo "[required-checks] gh auth is not configured for github.com" >&2
  exit 1
fi

checks_json="$(printf '%s\n' "${CHECKS[@]}" | jq -R . | jq -s .)"
checks_literal="$(jq -c . <<<"$checks_json")"

meta_query='query($owner:String!, $name:String!) { repository(owner:$owner, name:$name) { id branchProtectionRules(first:100) { nodes { id pattern } } } }'
if ! meta_json="$(gh api graphql -f query="$meta_query" -F owner="$OWNER" -F name="$NAME" 2>&1)"; then
  echo "$meta_json" >&2
  exit 1
fi

repo_id="$(jq -r '.data.repository.id // empty' <<<"$meta_json")"
rule_id="$(jq -r --arg pattern "$BRANCH" '.data.repository.branchProtectionRules.nodes[]? | select(.pattern == $pattern) | .id' <<<"$meta_json" | head -n1)"

if [[ -z "$repo_id" ]]; then
  echo "[required-checks] could not resolve repository id for $REPO" >&2
  exit 1
fi

if [[ -n "$rule_id" ]]; then
  mutation="mutation { updateBranchProtectionRule(input:{ branchProtectionRuleId:\"$rule_id\", requiresStatusChecks:true, requiresStrictStatusChecks:true, requiredStatusCheckContexts:$checks_literal, requiresApprovingReviews:true, requiredApprovingReviewCount:1, dismissesStaleReviews:true, requiresConversationResolution:true, isAdminEnforced:true, allowsForcePushes:false, allowsDeletions:false }) { branchProtectionRule { id pattern requiredStatusCheckContexts requiresStatusChecks requiresStrictStatusChecks requiresApprovingReviews requiredApprovingReviewCount requiresConversationResolution isAdminEnforced } } }"
  action="updated"
else
  mutation="mutation { createBranchProtectionRule(input:{ repositoryId:\"$repo_id\", pattern:\"$BRANCH\", requiresStatusChecks:true, requiresStrictStatusChecks:true, requiredStatusCheckContexts:$checks_literal, requiresApprovingReviews:true, requiredApprovingReviewCount:1, dismissesStaleReviews:true, requiresConversationResolution:true, isAdminEnforced:true, allowsForcePushes:false, allowsDeletions:false }) { branchProtectionRule { id pattern requiredStatusCheckContexts requiresStatusChecks requiresStrictStatusChecks requiresApprovingReviews requiredApprovingReviewCount requiresConversationResolution isAdminEnforced } } }"
  action="created"
fi

if ! result="$(gh api graphql -f query="$mutation" 2>&1)"; then
  if grep -q "Upgrade to GitHub Pro or make this repository public" <<<"$result"; then
    echo "[required-checks] blocked: GitHub branch protection is unavailable for this private repository on current plan." >&2
    echo "[required-checks] action needed: upgrade plan OR make repository public, then rerun this script." >&2
    echo "$result" >&2
    exit 2
  fi
  echo "$result" >&2
  exit 1
fi

echo "[required-checks] branch protection $action for $REPO:$BRANCH"
jq -r '.data.createBranchProtectionRule.branchProtectionRule // .data.updateBranchProtectionRule.branchProtectionRule' <<<"$result"

echo "[required-checks] note: run scripts/configure_merge_queue_ruleset.sh to enforce merge queue ruleset."
