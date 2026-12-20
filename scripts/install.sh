#!/usr/bin/env bash
# Gera o PomoBar.app e instala em /Applications, substituindo a versão anterior.
set -euo pipefail

cd "$(dirname "$0")/.."

./scripts/build-app.sh

DEST="/Applications/PomoBar.app"

# Fecha o app se estiver aberto, para não substituir um binário em uso.
if pgrep -x PomoBar >/dev/null; then
  echo "Fechando o PomoBar em execução..."
  pkill -x PomoBar
  sleep 1
fi

rm -rf "$DEST"
cp -R dist.noindex/PomoBar.app "$DEST"

echo "Instalado em $DEST"
echo "Para abrir: open \"$DEST\""
