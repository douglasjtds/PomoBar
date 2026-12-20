# ARCHITECTURE: PomoBar

## Visão geral

Swift Package Manager com um alvo executável. Sem Xcode. O `.app` é montado por um script shell que pega o binário compilado, coloca dentro da estrutura de bundle do macOS, adiciona o `Info.plist` e faz uma assinatura ad-hoc.

## Estrutura de pastas

```
PomoBar/
├── Package.swift
├── Sources/
│   └── PomoBar/
│       ├── PomoBarApp.swift          # @main, MenuBarExtra
│       ├── PomodoroEngine.swift   # lógica pura do timer (sem UI)
│       ├── TimerViewModel.swift   # ObservableObject que liga engine e UI
│       ├── MenuBarLabel.swift     # o que aparece na barra (ícone + mm:ss)
│       ├── MenuContent.swift      # conteúdo do menu (play, reset, durações, etc.)
│       ├── DurationSettings.swift # durações escolhidas no menu, salvas em UserDefaults
│       ├── LaunchAtLogin.swift    # "Abrir ao iniciar o Mac" (SMAppService)
│       └── Notifier.swift         # notificações + som
├── Tests/
│   └── PomoBarTests/
│       └── PomodoroEngineTests.swift
├── Resources/
│   ├── Info.plist
│   ├── en.lproj/              # textos em inglês com plural (Localizable.stringsdict)
│   └── pt-BR.lproj/           # traduções pt-BR (Localizable.strings + .stringsdict)
├── scripts/
│   ├── build-app.sh               # gera PomoBar.app em ./dist
│   └── install.sh                 # copia para /Applications
├── docs/
│   ├── SPEC.md
│   ├── ARCHITECTURE.md
│   ├── PROMPTS.md
│   └── DEVLOG.md
├── CLAUDE.md
├── README.md
└── LICENSE
```

## Camadas

### 1. `PomodoroEngine` (lógica pura)

- `struct` ou `final class` sem nenhum import de SwiftUI/AppKit (só `Foundation`).
- Estado: fase atual (`focus` / `shortBreak`), status (`idle` / `running` / `paused`), data de término (`endDate`) quando rodando, tempo restante congelado quando pausado, pomodoros concluídos.
- Operações: `start(now:)`, `pause(now:)`, `reset()`, `skip()`, `remainingTime(now:)`, `tick(now:)` (detecta fim de fase e avança).
- Recebe `now: Date` como parâmetro em vez de chamar `Date()` dentro. Isso deixa a lógica determinística e testável.

**Por que data de término e não contador?** Um contador que decrementa a cada segundo acumula atraso e quebra quando o Mac dorme. Calculando `endDate - now`, o tempo é sempre correto.

### 2. `TimerViewModel` (ponte)

- `@MainActor final class` com `ObservableObject` (ou `@Observable` se o alvo for macOS 14+).
- Dono do `PomodoroEngine` e de um único `Timer` de 1 segundo, com `tolerance` configurada (ex.: 0.2s) para o macOS agrupar wakeups e economizar energia.
- O `Timer` só existe enquanto o status é `running`. Pausado ou parado: nenhum timer ativo, CPU zero.
- Publica o texto formatado (`mm:ss`) e a fase atual para a UI.
- Chama o `Notifier` quando o engine indica que uma fase terminou.

### 3. UI (SwiftUI)

- `MenuBarExtra` com estilo `.menu` (menu nativo, mais leve que `.window`).
- O label é um `HStack` com `Image(systemName:)` + `Text` usando `.monospacedDigit()`.
- O conteúdo do menu é composto por `Button`s simples e `Divider`s. As durações usam `Menu` (submenu) com `Toggle`s, que aparecem com a marca ✓.

### Preferências: `DurationSettings`

- `struct` pequena que lê e grava as durações escolhidas no `UserDefaults` (chaves `focusMinutes` e `shortBreakMinutes`). Valor ausente ou fora das opções volta ao padrão.
- Recebe o `UserDefaults` no `init`: o app usa o `.standard`, os testes usam um domínio isolado.
- O engine não sabe de `UserDefaults`: recebe as durações prontas por `updateDurations(_:)`.

### Item de início: `LaunchAtLogin`

- Camada fina sobre `SMAppService.mainApp` (`ServiceManagement`, macOS 13+): `register()` e `unregister()`.
- Não guarda estado próprio: o sistema é a fonte da verdade, porque o usuário pode mudar nos Ajustes. O status é relido a cada abertura do menu (`NSMenu.didBeginTrackingNotification`) e depois de cada clique, nunca por tick.
- A conversão do status do sistema para o estado do menu (`state(for:hasBundle:)`) é uma função pura, testada.
- Limitação da assinatura ad-hoc: cada build gera uma assinatura nova, e o macOS pode tratar o app reinstalado como outro item, pedindo para religar ou mostrando de novo o aviso de item de segundo plano.

### 4. `Notifier`

- Pede permissão de notificação no primeiro uso.
- Dispara notificação local imediata no fim de cada fase.
- Toca um som do sistema (ex.: `NSSound(named: "Glass")`).
- Observação: `UserNotifications` só funciona com o app rodando como bundle `.app` com `CFBundleIdentifier`. Rodando com `swift run`, a notificação pode falhar; nesse caso, apenas registre no log e siga.

## Info.plist (pontos essenciais)

- `CFBundleIdentifier`: ex. `com.douglasjtds.pomobar`.
- `CFBundleExecutable`: `PomoBar`.
- `LSUIElement`: `true` (sem ícone no Dock).
- `LSMinimumSystemVersion`: `13.0`.
- `CFBundleDevelopmentRegion`: `en` e `CFBundleLocalizations`: `[en, pt-BR]`. É o que diz ao macOS quais idiomas o app oferece.

## Idiomas

- O código usa o texto em inglês como chave: literais do SwiftUI (`Button("Reset")`) já são `LocalizedStringKey`, e textos montados em código usam `String(localized:)`.
- As traduções ficam em `Resources/<idioma>.lproj/` e o `build-app.sh` copia essas pastas para `Contents/Resources/` do `.app`. O macOS cruza os idiomas preferidos do usuário com `CFBundleLocalizations` e carrega o `.lproj` certo via `Bundle.main`.
- Plurais (1 pomodoro / 3 pomodoros, 1 minuto / 5 minutos) ficam no `Localizable.stringsdict`. Em pt a regra "one" do CLDR cobre 0 e 1, por isso a chave `zero` explícita.
- Não usamos `resources:` do SwiftPM (`Bundle.module`): ele gera um bundle extra (`PomoBar_PomoBar.bundle`) que teria de ficar na raiz do `.app` e quebra a assinatura. String Catalog (`.xcstrings`) também ficou de fora: compilar exige o `xcstringstool` do Xcode.
- `Notifier.message`, `Notifier.describe` e `TimerViewModel.sessionSummary` recebem `bundle` e `locale` com padrão `.main`/`.current`; os testes passam a pasta `.lproj` do repositório para conferir os dois idiomas.

## Build e distribuição

- `swift build -c release` gera o binário otimizado.
- `scripts/build-app.sh` monta `dist.noindex/PomoBar.app/Contents/{MacOS,Resources,Info.plist}` e roda `codesign --force --sign - dist.noindex/PomoBar.app` (assinatura ad-hoc, suficiente para uso local).
- `build-app.sh` aceita duas variáveis opcionais: `PREBUILT_BIN` (usa um binário já compilado em vez de rodar o `swift build`) e `APP_DIR` (pasta de saída, padrão `dist.noindex`). Sem elas, o comportamento é o de sempre.
- `scripts/package-release.sh [ref]` gera a versão de distribuição: exporta o ref (padrão `HEAD`) com `git archive` numa pasta temporária, compila uma vez por arquitetura (`--triple arm64-apple-macosx13.0` e `x86_64-apple-macosx13.0`, porque o `--arch` duplo exige o `xcbuild` do Xcode), junta com `lipo -create`, monta o `.app` pelo `build-app.sh` da cópia exportada e cria `dist.noindex/PomoBar-<versão>.dmg` com `hdiutil` (app + atalho para `/Applications`). A versão vem do `CFBundleShortVersionString`.
- O `.dmg` é publicado à mão com `gh release create`.
- Sem notarização nem Developer ID nesta fase. Quem baixar do GitHub vai precisar liberar o app em Ajustes > Privacidade e Segurança; documentar isso no README.

## Testes

- Testes focados no `PomodoroEngine`, que é onde está a lógica.
- Atenção: com apenas as Command Line Tools, o `XCTest` pode não estar disponível. Verifique se `swift test` funciona. Se não funcionar, tente o framework Swift Testing (`import Testing`). Se nenhum funcionar sem Xcode, registre isso no README e mantenha o engine pequeno e fácil de verificar manualmente. Não instale o Xcode por causa disso.
