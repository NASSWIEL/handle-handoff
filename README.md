# handle-handoff — hooks de continuité de contexte pour Claude Code

Deux hooks de **handoff** (passation de contexte) pour [Claude Code](https://claude.com/claude-code).
Ils permettent à Claude de **retrouver le contexte** d'un projet et d'une tâche entre deux
sessions, ou après une compaction automatique du contexte — sans tout réexpliquer à chaque fois.

Le problème résolu : la fenêtre de contexte de Claude est limitée. Quand elle se remplit, Claude
« compacte » (résume et oublie des détails) ; et au démarrage d'une nouvelle session, il repart
de zéro. Ces hooks écrivent et entretiennent des **fichiers de mémoire** pour qu'une nouvelle
session reparte avec le bon contexte.

---

## Les deux fonctionnalités

### 1. Handoff global — `.claude/global-handoff.md`
Une **vue d'ensemble stable** du projet : ce que c'est, l'architecture, où se trouvent les choses,
l'état d'avancement général, et des **pointeurs** vers les documents importants.

- À chaque démarrage de session, le hook **vérifie si `.claude/global-handoff.md` existe**.
- S'il existe → il l'injecte automatiquement dans le contexte de Claude.
- S'il **n'existe pas** (et uniquement à un vrai `startup`/`resume`, pas dans un sous-agent) →
  le hook demande à Claude de le **créer automatiquement** en lançant 3–4 agents en arrière-plan
  qui explorent le code (README, manifestes, arborescence, historique git, et — si présent — les
  fichiers spec-kit), puis de synthétiser le fichier à partir du gabarit.

### 2. Handoff par tâche — `specs/<feature>/handoffs/<Txxx>.md`
Une **mémoire détaillée de la tâche en cours**, pour les tâches longues qui remplissent le contexte
avant d'être finies. Un seul fichier par identifiant de tâche (`T013`, `T014`, …).

- Tant qu'une tâche spec-kit est active (première ligne `- [ ]` dans le `tasks.md` de la feature
  courante), un court **rappel est injecté à chaque message** : « tiens à jour le handoff de cette
  tâche » (décisions, pièges, position exacte `fichier:ligne`, prochaine action).
- Les fichiers modifiés sont **suivis automatiquement** (hook après chaque Edit/Write/MultiEdit).
- Avant une compaction, un **flush** final est demandé (au mieux).

Pour reprendre une tâche dans une nouvelle session : il suffit d'ouvrir
`specs/<feature>/handoffs/<Txxx>.md` — il contient tout le nécessaire.

---

## Comment ça marche (les hooks)

| Hook Claude Code | Script | Rôle |
|------------------|--------|------|
| `SessionStart` | `session-start.sh` | Charge le handoff global, ou déclenche son bootstrap s'il manque |
| `UserPromptSubmit` | `live-handoff.sh` | Si une tâche est active, injecte le rappel `<task-handoff>` à chaque message |
| `PostToolUse` (Edit/Write/NotebookEdit/MultiEdit) | `post-edit-hook.sh` | Note les fichiers modifiés de la tâche active |
| `PreCompact` | `pre-compact-handoff.sh` | Flush final avant compaction (au mieux) |

Au cœur, un utilitaire **déterministe** identifie « la tâche active » :

- `active-task.sh` + `active_task.py` lisent `.specify/feature.json` (la feature courante), puis la
  **première ligne `- [ ]`** dans son `tasks.md`. C'est l'unique source de vérité ; les trois autres
  hooks l'appellent.
- `relpath.py` : petit utilitaire pour des chemins relatifs au dépôt.

Principe important : un hook **ne peut pas** lancer d'agents lui-même. Il **injecte une consigne**
et c'est Claude (la boucle principale) qui agit. De même, `PreCompact` ne peut pas réinjecter de
contexte *après* la compaction — c'est pourquoi le rappel à chaque message est le vrai garant de
fraîcheur, et le flush `PreCompact` n'est qu'un filet de sécurité.

---

## Principes de « context engineering »

Les gabarits et les consignes suivent quelques règles pour **maximiser l'utilité par token** :

- **Pointeurs d'abord** : on référence les chemins (`spec.md`, `plan.md`, `tasks.md`…) au lieu de
  recopier leur contenu.
- **Deltas seulement** : on ne note que ce que les fichiers référencés ne disent pas déjà
  (décisions, pièges, position exacte, prochaine action).
- **Sections fixes et scannables**, **limites de lignes** (global ≤ 60, tâche ≤ 80, compression si
  dépassement).
- **Test « démarrage à froid »** : un modèle sans aucun contexte doit pouvoir reprendre à partir du
  seul fichier de handoff.

---

## Prérequis

- **Claude Code** (les hooks utilisent le format de hooks `settings.json`).
- **Git** et **Python** disponibles dans le PATH.
- Un shell **bash** : natif sur macOS/Linux ; sur **Windows**, Claude Code exécute les hooks via
  **Git Bash** (fourni avec Git for Windows). Utilisez `python` (et non `python3`).
- **Le handoff par tâche nécessite un projet [spec-kit](https://github.com/github/spec-kit)**
  (présence de `.specify/feature.json` et de `specs/<feature>/tasks.md`). Le handoff **global**, lui,
  fonctionne sur n'importe quel projet.
- `jq` **n'est pas** nécessaire (tout le JSON est analysé avec Python).

---

## Installation

### Option A — script d'installation
```bash
bash install.sh /chemin/vers/votre/projet
```
Cela copie `hooks/` et `templates/` dans `<projet>/.claude/`. Ensuite, fusionnez manuellement
`settings.snippet.json` dans `<projet>/.claude/settings.json` (voir Option B, étape 3).

### Option B — installation manuelle
1. Copiez le dossier `hooks/` dans `<projet>/.claude/hooks/`.
2. Copiez le dossier `templates/` dans `<projet>/.claude/templates/`.
3. Fusionnez le contenu de `settings.snippet.json` dans `<projet>/.claude/settings.json`.
   - Si le fichier n'existe pas, créez-le avec le contenu du snippet.
   - S'il existe déjà avec d'autres hooks, ajoutez les entrées sous la clé `hooks` correspondante.
4. (Windows) Assurez-vous que les `.sh` restent en fins de ligne **LF** (le `.gitattributes` fourni
   s'en charge si vous versionnez le projet).

Les changements de `settings.json` sont pris en compte **immédiatement** (pas besoin de redémarrer).

### À versionner ou non (dans le projet cible)
- Ignorez (machine-local, régénérable) : `.claude/global-handoff.md` et
  `specs/*/handoffs/.*.touched`.
- Versionnez (mémoire de tâche durable) : `specs/*/handoffs/*.md`.

---

## Contenu du dépôt

```
hooks/
  session-start.sh          # SessionStart  — handoff global (charge / bootstrap)
  live-handoff.sh           # UserPromptSubmit — rappel handoff de tâche
  post-edit-hook.sh         # PostToolUse   — suivi des fichiers modifiés
  pre-compact-handoff.sh    # PreCompact    — flush final (au mieux)
  active-task.sh            # détecte la tâche active (wrapper)
  active_task.py            # détecte la tâche active (logique, pur Python)
  relpath.py                # utilitaire de chemin relatif
templates/
  global-handoff.template.md   # gabarit du handoff global
  task-handoff.template.md     # gabarit du handoff par tâche
settings.snippet.json       # bloc de hooks à fusionner dans .claude/settings.json
install.sh                  # installateur (copie hooks + templates)
.gitattributes              # force LF pour les *.sh
```

---

## Limites connues

- `PreCompact` est **au mieux** : la vraie garantie de fraîcheur est le rappel à chaque message.
- Le handoff **par tâche** suppose la structure **spec-kit** (`feature.json` + `tasks.md`).
- Les hooks **injectent des consignes** ; c'est le modèle qui écrit réellement les fichiers. La
  partie déterministe (détection de tâche, suivi des fichiers, déclenchement) est, elle, garantie.

---

## Crédit

Conçu pour Claude Code, en s'inspirant du projet
[claude-code-handoff](https://github.com/Sonovore/claude-code-handoff) (système de handoff de
session), puis adapté pour Windows et étendu avec le handoff **global** et le handoff **par tâche**
orientés spec-kit.
