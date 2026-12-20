#!/usr/bin/env bash
# Gera dist.noindex/PomoBar.app a partir do binário de release, sem Xcode.
#
# Um .app no macOS é só uma pasta com estrutura fixa:
#   PomoBar.app/Contents/Info.plist      metadados (bundle id, LSUIElement...)
#   PomoBar.app/Contents/MacOS/PomoBar   o executável
#   PomoBar.app/Contents/Resources/      AppIcon.icns (gerado por scripts/make-icon.swift)
#                                        e as traduções (en.lproj, pt-BR.lproj)
set -euo pipefail

cd "$(dirname "$0")/.."

# O sufixo .noindex faz o Spotlight ignorar a pasta: sem ele, a cópia do build
# aparece na busca ao lado da instalada em /Applications.
# APP_DIR permite montar o .app em outra pasta (o package-release.sh usa isso).
APP="${APP_DIR:-dist.noindex}/PomoBar.app"

if [[ -n "${PREBUILT_BIN:-}" ]]; then
  # Binário já compilado (ex.: o universal do package-release.sh): só empacota.
  BIN="$PREBUILT_BIN"
else
  # Compila otimizado. Sem a flag DEBUG, o modo POMOBAR_DEBUG_SHORT nem existe no binário.
  swift build -c release
  BIN="$(swift build -c release --show-bin-path)/PomoBar"
fi

# Recria o bundle do zero para não sobrar lixo de builds anteriores.
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/PomoBar"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
# Uma pasta .lproj por idioma; o macOS escolhe a que bate com o idioma do sistema.
cp -R Resources/*.lproj "$APP/Contents/Resources/"

# Assinatura ad-hoc ("-" = sem certificado). Basta para rodar nesta máquina e
# dá ao app uma identidade estável para o macOS lembrar a permissão de notificação.
codesign --force --sign - "$APP"

echo "App gerado em $APP"
echo "Tamanho: $(du -sh "$APP" | cut -f1)"
