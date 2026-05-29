# Task Handoff — <Txxx>: <task title from tasks.md>

> Volatile per-task memory. ONE file per task id, overwritten in place. Pointer-first +
> delta-only. COLD-START BAR: resume from THIS FILE ALONE with zero prior context.
> Keep <=80 lines; compress oldest decisions/done items first if over.

## Task
- Id / source: **<Txxx>** in `<feature>/tasks.md` (reference by id — line numbers move).
- Feature: `<feature>` (per `.specify/feature.json`).
- Goal (one line): <…>

## Acceptance (pointer)
- See `<feature>/spec.md` acceptance scenarios + `<feature>/plan.md`.
- Contract (if present): `<feature>/contracts/*.md`. Data model (if present): `<feature>/data-model.md`.
- Delta vs those docs (only what they DON'T say): <…>

## Decisions made this task (delta-only)
| Decision | Choice | Why (1 line) |
|----------|--------|--------------|
|          |        |              |

## Gotchas / blockers
- <non-obvious trap>
- Last error (if any): <exact message + where>

## Cursor (exact, refreshable)
- Working point: `path/to/file.ext:NNN` — <what's half-done>. (Re-verify file:line on resume.)
- Files touched this task: <folded in from .<Txxx>.touched>

## Status
- Done: <terse bullets>
- Left: <terse bullets>
- **Immediate next action:** <the single concrete step to take first on resume>
