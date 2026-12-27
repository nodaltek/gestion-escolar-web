#!/usr/bin/env bash
# Aplica solo lo que cambió en ORIGEN desde el commit guardado en sync-base.
set -euo pipefail
base=$(cat .github/sync-base)
git fetch -q "$ORIGEN" HEAD
nuevo=$(git rev-parse FETCH_HEAD)
[ "$base" = "$nuevo" ] && { echo "Sin cambios"; exit 0; }

git config user.name "github-actions[bot]"
git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
git checkout -q -B sincronizar/origen
git diff --binary "$base" "$nuevo" -- . ':(exclude).github' ':(exclude).claude' \
  ':(exclude).idea' ':(exclude).vscode' ':(exclude)*.code-workspace' \
  ':(exclude,glob)**/__pycache__/**' ':(exclude,glob)**/.DS_Store' > /tmp/cambios.patch
if [ -s /tmp/cambios.patch ]; then git apply -3 --index /tmp/cambios.patch; fi
echo "$nuevo" > .github/sync-base
git add .github/sync-base
git commit -q -m "sync: cambios del repositorio de origen"
[ "${SOLO_PROBAR:-}" ] && { git show --stat HEAD; exit 0; }
git push -f origin sincronizar/origen
[ "$(gh pr list --head sincronizar/origen --json number -q length)" = 0 ] || exit 0
gh pr create --base main --head sincronizar/origen \
  --title "Sincronizar cambios de origen" --body "Revisar antes de fusionar." \
  || echo "::warning::Abre el PR a mano desde la rama sincronizar/origen"
