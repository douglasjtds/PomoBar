#!/usr/bin/env bash
# Roda os testes com Swift Testing usando só as Command Line Tools (sem Xcode).
#
# Por que este script existe: as Command Line Tools trazem o Testing.framework,
# mas numa pasta onde o compilador não procura por padrão. As flags precisam ir
# pela linha de comando: colocadas no Package.swift, elas não chegam no runner
# de testes gerado pelo SwiftPM, e "swift test" passa sem rodar teste nenhum.
# Detalhes no docs/DEVLOG.md (Etapa 0).
#
# O -disable-cross-import-overlays existe porque as Command Line Tools trazem o
# _Testing_Foundation.framework sem o módulo Swift dentro. Sem a flag, qualquer
# teste que importa Testing e Foundation juntos falha com "no such module".
# Detalhes no docs/DEVLOG.md (Etapa 2).
set -euo pipefail

cd "$(dirname "$0")/.."

FRAMEWORKS="$(xcode-select -p)/Library/Developer/Frameworks"

swift test \
  -Xswiftc -F -Xswiftc "$FRAMEWORKS" \
  -Xswiftc -Xfrontend -Xswiftc -disable-cross-import-overlays \
  -Xlinker -F -Xlinker "$FRAMEWORKS" \
  -Xlinker -rpath -Xlinker "$FRAMEWORKS" \
  "$@"
