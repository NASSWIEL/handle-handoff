#!/bin/bash
# UserPromptSubmit hook — TASK-LEVEL HANDOFF.
# If a spec-kit task is active (first '- [ ]' line in the current feature's tasks.md),
# inject a directive on every turn telling the model to keep that task's per-task handoff
# fresh. If no task is active, do nothing.

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

AT="$("$SCRIPT_DIR/active-task.sh" 2>/dev/null || true)"
FEATURE="$(printf '%s' "$AT" | grep '^FEATURE=' | cut -d= -f2- || true)"
TASK="$(printf '%s' "$AT" | grep '^TASK=' | cut -d= -f2- || true)"

if [ -z "$TASK" ] || [ -z "$FEATURE" ]; then
    exit 0
fi

HANDOFF_REL="$FEATURE/handoffs/$TASK.md"
TOUCHED_REL="$FEATURE/handoffs/.$TASK.touched"
cat << DIRECTIVE
<task-handoff>
Active spec-kit task: $TASK (feature $FEATURE).
Maintain EXACTLY ONE file: $HANDOFF_REL (create if missing, OVERWRITE in place — never a variant).
Use the template at .claude/templates/task-handoff.template.md.
Pointer-first + delta-only: capture only what $FEATURE/tasks.md, spec.md, and plan.md do NOT
already state — decisions, gotchas, exact file:line cursor, last error, immediate next action.
Reference the task by id ($TASK), never by line number.
If $TOUCHED_REL exists, fold its file list into the handoff's "Files touched" section, then clear it.
Keep <=80 lines; compress oldest decisions/done items if over.
If nothing material changed this turn, skip the write.
COLD-START BAR: a model with zero prior context must resume from $HANDOFF_REL alone.
</task-handoff>
DIRECTIVE

exit 0
