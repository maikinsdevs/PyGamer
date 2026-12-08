#!/usr/bin/env bash
# One-time repo configuration for the draft-release flow.
# Requires: gh (authenticated as a repo admin). Usage: bash scripts/setup-repo.sh owner/repo
# Re-running will fail on the ruleset steps if they already exist (HTTP 422); delete them first.
set -euo pipefail
REPO="${1:?usage: setup-repo.sh owner/repo}"

echo "==> Merge settings (squash only, auto-delete merged branches)"
gh api --method PATCH "repos/$REPO" \
  -F allow_squash_merge=true -F allow_merge_commit=false -F allow_rebase_merge=false \
  -F delete_branch_on_merge=true >/dev/null

echo "==> Actions: read-only token by default (workflows request write explicitly)"
gh api --method PUT "repos/$REPO/actions/permissions/workflow" \
  -f default_workflow_permissions=read -F can_approve_pull_request_reviews=false

echo "==> Branch ruleset for the default branch"
gh api --method POST "repos/$REPO/rulesets" --input - >/dev/null <<'JSON'
{
  "name": "protect-main",
  "target": "branch",
  "enforcement": "active",
  "conditions": { "ref_name": { "include": ["~DEFAULT_BRANCH"], "exclude": [] } },
  "rules": [
    { "type": "deletion" },
    { "type": "non_fast_forward" },
    {
      "type": "pull_request",
      "parameters": {
        "required_approving_review_count": 0,
        "dismiss_stale_reviews_on_push": true,
        "require_code_owner_review": false,
        "require_last_push_approval": false,
        "required_review_thread_resolution": false
      }
    },
    {
      "type": "required_status_checks",
      "parameters": {
        "strict_required_status_checks_policy": false,
        "required_status_checks": [ { "context": "verify" } ]
      }
    }
  ]
}
JSON

echo "==> Tag ruleset: release tags can't be moved or deleted (creation stays open for the workflow)"
gh api --method POST "repos/$REPO/rulesets" --input - >/dev/null <<'JSON'
{
  "name": "protect-release-tags",
  "target": "tag",
  "enforcement": "active",
  "conditions": { "ref_name": { "include": ["refs/tags/v*"], "exclude": [] } },
  "rules": [ { "type": "update" }, { "type": "deletion" } ]
}
JSON

echo "Done. Review under Settings > Rules."
