#!/bin/bash
# PostToolUse hook (Edit|Write|NotebookEdit|MultiEdit) — TASK-LEVEL HANDOFF support.
# Deterministically records each touched file (repo-relative, deduped) into a scratch
# file for the active task. The next-turn <task-handoff> directive folds it into the handoff.
# No model involved here. If no task is active, do nothing.
#
# Windows-adapted: parses the stdin JSON with python (jq is not required).

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

INPUT=$(cat 2>/dev/null || true)
FILE_PATH=$(printf '%s' "$INPUT" | python -c 'import sys, json
try:
    d = json.load(sys.stdin)
    ti = d.get("tool_input", {}) or {}
    print(ti.get("file_path") or ti.get("notebook_path") or "")
except Exception:
    print("")' 2>/dev/null || true)

if [ -z "$FILE_PATH" ]; then
    exit 0
fi

REPO_ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
AT="$("$SCRIPT_DIR/active-task.sh" 2>/dev/null || true)"
FEATURE="$(printf '%s' "$AT" | grep '^FEATURE=' | cut -d= -f2- || true)"
TASK="$(printf '%s' "$AT" | grep '^TASK=' | cut -d= -f2- || true)"

if [ -n "$TASK" ] && [ -n "$FEATURE" ]; then
    HANDOFF_DIR="$REPO_ROOT/$FEATURE/handoffs"
    SCRATCH="$HANDOFF_DIR/.$TASK.touched"
    mkdir -p "$HANDOFF_DIR"
    REL="$(python "$SCRIPT_DIR/relpath.py" "$REPO_ROOT" "$FILE_PATH" 2>/dev/null || printf '%s' "$FILE_PATH")"
    python - "$SCRATCH" "$REL" << 'PY' 2>/dev/null || true
import sys, os
scratch, rel = sys.argv[1], sys.argv[2]
seen = set(open(scratch, encoding="utf-8").read().splitlines()) if os.path.exists(scratch) else set()
if rel and rel not in seen:
    with open(scratch, "a", encoding="utf-8") as f:
        f.write(rel + "\n")
PY
fi

exit 0
