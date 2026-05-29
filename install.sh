#!/bin/bash
# Installe les hooks de handoff dans un projet Claude Code cible.
# Usage : bash install.sh /chemin/vers/votre/projet
#
# Copie hooks/ et templates/ dans <projet>/.claude/, puis rappelle l'étape de fusion
# du snippet settings.json. Ne touche jamais à votre settings.json existant.

set -euo pipefail

TARGET="${1:-}"
if [ -z "$TARGET" ] || [ ! -d "$TARGET" ]; then
    echo "Usage : bash install.sh /chemin/vers/votre/projet" >&2
    echo "(le dossier cible doit exister et être un projet utilisant Claude Code)" >&2
    exit 1
fi

SRC="$(cd "$(dirname "$0")" && pwd)"

mkdir -p "$TARGET/.claude/hooks" "$TARGET/.claude/templates"
cp "$SRC/hooks/"*        "$TARGET/.claude/hooks/"
cp "$SRC/templates/"*    "$TARGET/.claude/templates/"
chmod +x "$TARGET/.claude/hooks/"*.sh 2>/dev/null || true

echo "[OK] Hooks copiés dans : $TARGET/.claude/hooks/"
echo "[OK] Templates copiés dans : $TARGET/.claude/templates/"
echo ""
echo "Dernière étape (manuelle) : fusionnez le contenu de settings.snippet.json"
echo "dans $TARGET/.claude/settings.json (créez le fichier s'il n'existe pas)."
echo "Voir le README, section « Installation »."
