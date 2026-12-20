#!/usr/bin/env bash
# Gera dist.noindex/PomoBar-<versão>.dmg para distribuir numa release do GitHub.
#
# Uso: ./scripts/package-release.sh [ref]     (ref padrão: HEAD)
#
# - Compila a partir de um commit fechado, exportado numa pasta temporária, e
#   nunca da pasta de trabalho: mudanças não commitadas não vão parar na release.
# - Binário universal (Apple Silicon + Intel) só com as Command Line Tools.
# - .dmg simples: o app e um atalho para /Applications, para arrastar e instalar.
set -euo pipefail

cd "$(dirname "$0")/.."

REF="${1:-HEAD}"
OUT_DIR="$PWD/dist.noindex"

if [[ -n "$(git status --porcelain)" ]]; then
  echo "Aviso: há mudanças não commitadas. Elas NÃO entram no pacote (usando $REF)."
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/src" "$TMP/stage" "$OUT_DIR"

# git archive exporta exatamente o conteúdo do commit, sem .git nem arquivos ignorados.
git archive "$REF" | tar -x -C "$TMP/src"
COMMIT="$(git rev-parse --short "$REF")"

VERSION="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$TMP/src/Resources/Info.plist")"

# O jeito "oficial" seria `swift build --arch arm64 --arch x86_64`, mas ele exige o
# xcbuild, que só vem com o Xcode. Então compilamos uma vez por arquitetura
# (--triple) e juntamos as duas num binário "fat" com o lipo.
BINS=()
for ARCH in arm64 x86_64; do
  TRIPLE="$ARCH-apple-macosx13.0"
  echo "Compilando para $ARCH..."
  (cd "$TMP/src" && swift build -c release --triple "$TRIPLE")
  BINS+=("$(cd "$TMP/src" && swift build -c release --triple "$TRIPLE" --show-bin-path)/PomoBar")
done
lipo -create -output "$TMP/PomoBar" "${BINS[@]}"
LIPO_INFO="$(lipo -info "$TMP/PomoBar")"
for ARCH in arm64 x86_64; do
  [[ "$LIPO_INFO" == *"$ARCH"* ]] || { echo "Erro: falta $ARCH no binário universal."; exit 1; }
done

# Reaproveita o build-app.sh da própria cópia exportada (ícone, traduções,
# Info.plist e assinatura ad-hoc, que acontece depois do lipo).
(cd "$TMP/src" && PREBUILT_BIN="$TMP/PomoBar" APP_DIR="$TMP/stage" ./scripts/build-app.sh)

# Um ref antigo, de antes do PREBUILT_BIN/APP_DIR, ignoraria o binário universal
# e montaria o app em outro lugar. Confere que o .app certo saiu com as duas arquiteturas.
APP_ARCHS="$(lipo -archs "$TMP/stage/PomoBar.app/Contents/MacOS/PomoBar" 2>/dev/null || true)"
if [[ "$APP_ARCHS" != *arm64* || "$APP_ARCHS" != *x86_64* ]]; then
  echo "Erro: o .app não saiu universal (arquiteturas: ${APP_ARCHS:-nenhuma})."
  echo "O scripts/build-app.sh de $REF aceita PREBUILT_BIN e APP_DIR?"
  exit 1
fi

# O atalho para /Applications é o que faz a janela do .dmg virar "arraste para instalar".
ln -s /Applications "$TMP/stage/Applications"

DMG="$OUT_DIR/PomoBar-$VERSION.dmg"
# UDZO = imagem compactada e só de leitura, o formato usual de distribuição.
hdiutil create -volname PomoBar -srcfolder "$TMP/stage" -format UDZO -ov "$DMG" >/dev/null

echo
echo "Versão:  $VERSION ($REF = $COMMIT)"
echo "$LIPO_INFO"
echo "App:     $(du -sh "$TMP/stage/PomoBar.app" | cut -f1)"
echo "DMG:     $DMG ($(du -h "$DMG" | cut -f1))"
