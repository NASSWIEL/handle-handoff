#!/bin/bash
# active-task.sh [feature_dir_override]
# Single source of truth for the active spec-kit task. Called by live-handoff.sh,
# post-edit-hook.sh and pre-compact-handoff.sh — none of them re-parse tasks.md.
#
# Prints two lines:
#   FEATURE=<repo-relative dir | empty>
#   TASK=<Txxx | empty>   (empty when the current feature's tasks.md has no '- [ ]' line)
#
# Windows-safe: pure python parsing (no jq, no `sed -i`), `python` not `python3`.

set -euo pipefail
REPO_ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
python "$REPO_ROOT/.claude/hooks/active_task.py" "$REPO_ROOT" "${1:-}"
