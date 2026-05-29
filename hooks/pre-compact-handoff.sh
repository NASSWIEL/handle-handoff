#!/bin/bash
# PreCompact hook — best-effort final flush before context compaction.
# NOTE: PreCompact cannot inject context AFTER compaction — the every-turn directive
# (live-handoff.sh) is the real freshness guarantee. This is a last write only.
#
# If a task is active, flush its per-task handoff; otherwise refresh the global handoff.
# Never blocks on user input (compaction can be instant/automatic).

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

RAW="$(cat 2>/dev/null || true)"
TRIGGER="$(printf '%s' "$RAW" | python -c 'import sys, json
try:
    print(json.load(sys.stdin).get("trigger") or "auto")
except Exception:
    print("auto")' 2>/dev/null || echo auto)"

AT="$("$SCRIPT_DIR/active-task.sh" 2>/dev/null || true)"
FEATURE="$(printf '%s' "$AT" | grep '^FEATURE=' | cut -d= -f2- || true)"
TASK="$(printf '%s' "$AT" | grep '^TASK=' | cut -d= -f2- || true)"

if [ -n "$TASK" ] && [ -n "$FEATURE" ]; then
    FLUSH="Active spec-kit task $TASK: flush $FEATURE/handoffs/$TASK.md NOW (use .claude/templates/task-handoff.template.md; fold in $FEATURE/handoffs/.$TASK.touched; refresh the cursor + immediate next action). <=80 lines, pointer-first, delta-only."
else
    FLUSH="No active task. If .claude/global-handoff.md exists and the high-level project state changed, refresh it (overwrite in place, <=60 lines, pointer-first)."
fi

cat << DIRECTIVE
<pre-compact-handoff trigger=$TRIGGER>
Context compaction is about to happen — do a BEST-EFFORT final flush now. (This cannot inject
context after compaction; the every-turn directive is the real guarantee.)
$FLUSH
Do NOT block on user input. After compaction, read the flushed file(s) before anything else.
</pre-compact-handoff>
DIRECTIVE

exit 0
