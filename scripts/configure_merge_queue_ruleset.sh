#!/usr/bin/env bash
set -euo pipefail

REPO="${1:-$(gh repo view --json nameWithOwner --jq .nameWithOwner)}"
BRANCH="${2:-main}"
RULESET_NAME="${RULESET_NAME:-main-merge-queue-required-checks}"

if [[ "$REPO" != */* ]]; then
  echo "[merge-queue] invalid repo format: $REPO (expected OWNER/REPO)" >&2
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
  echo "[merge-queue] no checks configured" >&2
  exit 1
fi

if ! command -v gh >/dev/null 2>&1; then
  echo "[merge-queue] gh CLI not found" >&2
  exit 1
fi

if ! command -v jq >/dev/null 2>&1; then
  echo "[merge-queue] jq not found" >&2
  exit 1
fi

if ! gh auth status -h github.com >/dev/null 2>&1; then
  echo "[merge-queue] gh auth is not configured for github.com" >&2
  exit 1
fi

checks_graphql=""
for check in "${CHECKS[@]}"; do
  if [[ -n "$checks_graphql" ]]; then
    checks_graphql+=" ,"
  fi
  checks_graphql+="{context:\"$check\"}"
done

meta_query='query($owner:String!, $name:String!) { repository(owner:$owner, name:$name) { id rulesets(first:100, targets:[BRANCH]) { nodes { id name } } } }'
meta_json="$(gh api graphql -f query="$meta_query" -F owner="$OWNER" -F name="$NAME")"

repo_id="$(jq -r '.data.repository.id // empty' <<<"$meta_json")"
ruleset_id="$(jq -r --arg n "$RULESET_NAME" '.data.repository.rulesets.nodes[]? | select(.name == $n) | .id' <<<"$meta_json" | head -n1)"

if [[ -z "$repo_id" ]]; then
  echo "[merge-queue] could not resolve repository id for $REPO" >&2
  exit 1
fi

rules_block="[ { type:REQUIRED_STATUS_CHECKS, parameters:{ requiredStatusChecks:{ requiredStatusChecks:[ $checks_graphql ], strictRequiredStatusChecksPolicy:true, doNotEnforceOnCreate:false } } }, { type:PULL_REQUEST, parameters:{ pullRequest:{ dismissStaleReviewsOnPush:true, requireCodeOwnerReview:false, requireLastPushApproval:false, requiredApprovingReviewCount:1, requiredReviewThreadResolution:true } } }, { type:MERGE_QUEUE, parameters:{ mergeQueue:{ checkResponseTimeoutMinutes:60, groupingStrategy:ALLGREEN, maxEntriesToBuild:5, maxEntriesToMerge:5, mergeMethod:SQUASH, minEntriesToMerge:1, minEntriesToMergeWaitMinutes:0 } } } ]"
conditions_block="{ refName:{ include:[\"refs/heads/$BRANCH\"], exclude:[] } }"

if [[ -n "$ruleset_id" ]]; then
  mutation="mutation { updateRepositoryRuleset(input:{ repositoryRulesetId:\"$ruleset_id\", name:\"$RULESET_NAME\", target:BRANCH, enforcement:ACTIVE, conditions:$conditions_block, rules:$rules_block, bypassActors:[] }) { ruleset { id name target enforcement } } }"
  action="updated"
else
  mutation="mutation { createRepositoryRuleset(input:{ sourceId:\"$repo_id\", name:\"$RULESET_NAME\", target:BRANCH, enforcement:ACTIVE, conditions:$conditions_block, rules:$rules_block, bypassActors:[] }) { ruleset { id name target enforcement } } }"
  action="created"
fi

if ! result="$(gh api graphql -f query="$mutation" 2>&1)"; then
  if grep -q "Invalid rules: 'Merge queue'" <<<"$result"; then
    echo "[merge-queue] blocked: MERGE_QUEUE rule is not available for $REPO." >&2
    echo "[merge-queue] use an organization-owned repository with merge queue support." >&2
    echo "$result" >&2
    exit 2
  fi
  echo "$result" >&2
  exit 1
fi

echo "[merge-queue] ruleset $action for $REPO:$BRANCH"
jq -r '.data.createRepositoryRuleset.ruleset // .data.updateRepositoryRuleset.ruleset' <<<"$result"
