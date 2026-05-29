# handle-handoff

Hooks de **passation de contexte** pour [Claude Code](https://claude.com/claude-code).
Ils permettent à Claude de retrouver le contexte d'un projet et d'une tâche entre deux sessions
(ou après une compaction automatique), sans tout réexpliquer.

## Les deux fonctionnalités

**1. Handoff global** — `.claude/global-handoff.md`
Vue d'ensemble stable du projet (architecture, où sont les choses, état, pointeurs).
Au démarrage : le hook le charge s'il existe, sinon il demande à Claude de **le créer** via
quelques agents en arrière-plan qui explorent le code.

**2. Handoff par tâche** — `specs/<feature>/handoffs/<Txxx>.md`
Mémoire détaillée de la tâche en cours (un fichier par tâche). Pour reprendre une tâche dans une
nouvelle session, il suffit d'ouvrir ce fichier. *(Nécessite un projet [spec-kit](https://github.com/github/spec-kit).)*

## Comment ça marche

| Hook | Script | Rôle |
|------|--------|------|
| `SessionStart` | `session-start.sh` | Charge le handoff global, ou déclenche sa création s'il manque |
| `UserPromptSubmit` | `live-handoff.sh` | Si une tâche est active : rappelle à Claude de tenir le handoff à jour (1×/message) |
| `PostToolUse` | `post-edit-hook.sh` | Note les fichiers modifiés (liste légère, à chaque edit) |
| `PreCompact` | `pre-compact-handoff.sh` | Flush final avant compaction (au mieux) |

Sous le capot, `active-task.sh` / `active_task.py` détecte la tâche active (1ʳᵉ ligne `- [ ]` du
`tasks.md` courant) — c'est l'unique source de vérité.

**Important :** un hook ne peut pas écrire les fichiers lui-même, il **injecte une consigne** et
c'est Claude qui écrit. Donc le fichier `.md` est mis à jour **par Claude, ~1× par message** (et
seulement si quelque chose a changé) — pas à chaque edit. À chaque edit, seule une **liste de
chemins** (`.Txxx.touched`) est complétée ; Claude la replie ensuite dans le handoff.

## Prérequis

- Claude Code, Git, Python dans le PATH.
- Un shell **bash** (sur Windows : **Git Bash**, fourni avec Git). Utiliser `python`, pas `python3`.
- `jq` inutile (JSON analysé avec Python).
- Le handoff **par tâche** suppose spec-kit ; le handoff **global** marche partout.

## Installation

```bash
# Option A — script
bash install.sh /chemin/vers/votre/projet

# Option B — manuel
#  1. copier hooks/ et templates/ dans <projet>/.claude/
#  2. fusionner settings.snippet.json dans <projet>/.claude/settings.json
```
Les changements de `settings.json` sont pris en compte immédiatement.

Dans le projet cible : **ignorer** `.claude/global-handoff.md` et `specs/*/handoffs/.*.touched` ;
**versionner** `specs/*/handoffs/*.md`.

## Contenu

```
hooks/        session-start.sh · live-handoff.sh · post-edit-hook.sh · pre-compact-handoff.sh
              active-task.sh · active_task.py · relpath.py
templates/    global-handoff.template.md · task-handoff.template.md
settings.snippet.json · install.sh · .gitattributes
```

## Crédit

Inspiré de [claude-code-handoff](https://github.com/Sonovore/claude-code-handoff), adapté pour
Windows et étendu (handoff global + handoff par tâche spec-kit).
