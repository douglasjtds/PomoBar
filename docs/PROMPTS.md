# PROMPTS: PomoBar

Prompts para usar em sequência no agente de código. Uma etapa por sessão (ou por vez). Não avance sem os critérios de aceite batidos e o commit feito.

Antes de qualquer etapa, o agente deve ler `CLAUDE.md`, `docs/SPEC.md` e `docs/ARCHITECTURE.md`.

Regra para todas as etapas: antes do commit, adicionar a entrada da etapa no `docs/DEVLOG.md` (formato definido no próprio arquivo) e atualizar a seção **Progress** e a linha de **Status** do `README.md` (regra detalhada no `CLAUDE.md`). O commit da etapa inclui o DEVLOG e o README.

---

## Etapa 0: Verificar o ambiente

```
Leia CLAUDE.md, docs/SPEC.md e docs/ARCHITECTURE.md.

Antes de escrever código, verifique o ambiente sem instalar nada:
1. Rode `xcode-select -p` e `swift --version`.
2. Rode `sw_vers` para saber a versão do macOS.
3. Crie um pacote descartável em /tmp e teste se `swift test` funciona com XCTest e, se não, com Swift Testing.

Me reporte: versão do Swift, versão do macOS, se MenuBarExtra é suportado (macOS 13+) e qual framework de teste funciona. Não crie nada no repositório nesta etapa. Apague o pacote de /tmp no fim.
```

**Aceite:** relatório do ambiente, nada instalado, nada alterado no repo.

---

## Etapa 1: Esqueleto do app na barra de menus

```
Crie o esqueleto do projeto seguindo docs/ARCHITECTURE.md:
- Package.swift com um alvo executável "PomoBar", plataforma mínima macOS 13, zero dependências.
- PomoBarApp.swift com @main e um MenuBarExtra (estilo .menu) mostrando o texto fixo "25:00" com .monospacedDigit() e um ícone SF Symbol.
- Menu com apenas o botão "Sair" (NSApplication.shared.terminate).
- Resources/Info.plist com LSUIElement = true e os campos de docs/ARCHITECTURE.md.
- .gitignore para Swift/SPM (.build/, dist/, .DS_Store).

Compile com `swift build` e rode com `swift run`. Explique em poucas linhas o que é o MenuBarExtra e o @main, porque estou aprendendo Swift.
```

**Aceite:** `25:00` aparece na barra de menus, "Sair" fecha o app, sem janela.
**Commit:** `chore: scaffold menu bar app with swift package manager`

---

## Etapa 2: Engine do Pomodoro (lógica pura)

```
Implemente PomodoroEngine.swift conforme docs/ARCHITECTURE.md, importando só Foundation.

Requisitos:
- Fases: focus (25 min) e shortBreak (5 min). Durações como constantes fáceis de mudar.
- Status: idle, running, paused.
- O tempo restante é calculado a partir de endDate, nunca decrementando um contador.
- Todas as operações recebem `now: Date` como parâmetro.
- tick(now:) detecta fim de fase, avança para a próxima fase em status idle, incrementa pomodoros concluídos quando um foco termina e retorna um evento indicando que a fase terminou.

Escreva testes para: start, pause e resume preservando o tempo, reset, skip, fim de foco indo para pausa, fim de pausa indo para foco, contador de pomodoros. Use o framework que funcionou na Etapa 0. Não ligue nada na UI ainda.
```

**Aceite:** testes passando (ou, sem framework disponível, verificação manual documentada).
**Commit:** `feat: add pomodoro engine with phase and timing logic`

---

## Etapa 3: Ligar o engine à barra de menus

```
Implemente TimerViewModel.swift, MenuBarLabel.swift e MenuContent.swift.

- O label mostra ícone da fase (um para foco, outro para pausa) + tempo restante em mm:ss, com .monospacedDigit().
- O menu tem: Play/Pause (um botão que alterna o título), Reset, Pular fase, um texto "Pomodoros hoje: N", Divider e Sair.
- Um único Timer de 1 segundo com tolerance de 0.2s, que só existe enquanto o status é running. Ao pausar ou parar, invalide o timer.
- Nenhum trabalho pesado no tick: só recalcular o texto.

Para testar rápido, permita reduzir as durações via variável de ambiente (ex.: POMOBAR_DEBUG_SHORT=1 deixa foco em 10s e pausa em 5s). Isso não pode afetar o build de release normal.
```

**Aceite:** countdown funcionando na barra, play/pause/reset/pular corretos, fase alterna, CPU ~0% quando pausado (conferir no Monitor de Atividade).
**Commit:** `feat: show live countdown and controls in menu bar`

---

## Etapa 4: Notificação e som no fim da fase

```
Implemente Notifier.swift conforme docs/ARCHITECTURE.md.

- Pedir permissão de notificação na primeira vez que o timer é iniciado (não ao abrir o app).
- No fim do foco: notificação "Foco concluído" com corpo "Hora da pausa de 5 minutos".
- No fim da pausa: notificação "Pausa concluída" com corpo "Bora voltar ao foco".
- Tocar um som curto do sistema nos dois casos.
- Se UserNotifications falhar (ex.: rodando via swift run, sem bundle), não quebrar: só tocar o som e registrar no log.
```

**Aceite:** com `POMOBAR_DEBUG_SHORT=1`, som toca no fim de cada fase; notificação aparece quando rodando como .app (validar de verdade na Etapa 5).
**Commit:** `feat: notify and play sound when a phase ends`

---

## Etapa 5: Empacotar como .app

```
Crie scripts/build-app.sh e scripts/install.sh conforme docs/ARCHITECTURE.md.

build-app.sh:
- swift build -c release
- monta dist/PomoBar.app/Contents/MacOS/PomoBar e Contents/Info.plist
- assina ad-hoc com codesign --force --sign -
- imprime o tamanho final do .app

install.sh:
- roda build-app.sh e copia dist/PomoBar.app para /Applications, substituindo a versão anterior (fechando o app se estiver aberto).

Scripts com `set -euo pipefail`, comentados em português, executáveis.
```

**Aceite:** `PomoBar.app` abre pelo Finder, sem ícone no Dock, notificações funcionando, tamanho < 5 MB, RAM < 30 MB no Monitor de Atividade.
**Commit:** `chore: add scripts to build and install the app bundle`

---

## Etapa 6: Atualizar o README para o GitHub

```
O README.md e o LICENSE (MIT) já existem. Atualize o README.md (em inglês, o repositório é vitrine para vagas internacionais) com o estado real do projeto:
- Troque o status "in development" pelo estado atual.
- Adicione um screenshot da barra de menus em docs/screenshot.png (deixe um placeholder se ainda não houver imagem).
- Preencha a seção de build e instalação com os comandos reais dos scripts.
- Explique como liberar o app no Gatekeeper, já que ele não é notarizado.
- Preencha a tabela de metas com os números reais medidos (RAM, CPU, tamanho).
Mantenha o tom direto, sem marketing.
```

**Aceite:** README claro o bastante para alguém clonar, compilar e usar.
**Commit:** `docs: update readme with build instructions and measured numbers`

---

## Etapa 7: Rascunho do post no LinkedIn

```
Leia o docs/DEVLOG.md inteiro e o README.md.

Escreva um rascunho de post para o LinkedIn em POST.md, na raiz do repositório, com a versão em inglês primeiro e a versão em português depois (separadas por uma linha).

Diretrizes:
- Gancho na primeira linha: o problema real (largar o celular para usar Pomodoro).
- Contar 2 ou 3 decisões técnicas com números reais medidos (ex.: RAM, tamanho do app, zero dependências, sem Xcode).
- Um aprendizado honesto ou perrengue do DEVLOG.
- Fechar com o link do repositório e um convite para feedback.
- Tom de dev contando o que construiu, sem jargão de marketing, sem emojis em excesso, sem travessões.
- Inglês natural, não tradução literal do português (e vice-versa).
- Máximo de ~1300 caracteres por versão.

Não publique nada, só o arquivo. Esse arquivo não vai para o commit.
```

**Aceite:** rascunho pronto para revisar e postar.

---

## Etapas opcionais (só depois do MVP)

### 8a: Iniciar com o macOS

```
Adicione a opção "Abrir ao iniciar o Mac" no menu, usando SMAppService.mainApp (macOS 13+). Um toggle simples, persistido pelo próprio sistema. Explique as limitações disso para um app assinado ad-hoc.
```

### 8b: Pausa longa

```
Adicione pausa longa de 15 minutos a cada 4 pomodoros concluídos. Atualize o engine, os testes e o docs/SPEC.md.
```

### 8d: Resumo da sessão

```
Troque a linha "Pomodoros hoje: N" do menu por um resumo da sessão: "Nesta sessão: N pomodoros · Xh Ymin de foco". Conte só os focos concluídos (pular e reiniciar não somam). O resumo zera ao fechar o app: sem persistência, sem histórico, sem gráfico. Atualize o engine, os testes e o docs/SPEC.md.
```

### 8c: Durações configuráveis

```
Permita escolher duração de foco e pausa por um submenu com opções fixas (ex.: foco 25/50, pausa 5/10), salvando em UserDefaults. Sem janela de preferências.
```

### 8e: Idioma do sistema

```
Faça o idioma do app acompanhar o idioma do macOS: português do Brasil quando o sistema estiver em pt-BR, inglês em qualquer outro (inglês é a base e o fallback). Sem dependências e sem Xcode: arquivos .lproj copiados pelo build-app.sh, Bundle.main, plurais em .stringsdict. Teste os textos nos dois idiomas. Atualize SPEC, ARCHITECTURE e a versão para 1.1.0.
```

---

## Etapa 9: Distribuição: release no GitHub com .dmg

```
Crie scripts/package-release.sh para distribuir o app por download, sem clonar o projeto:
- gera o app a partir de um commit fechado (HEAD por padrão, ou o ref passado), exportado com git archive numa pasta temporária, nunca da pasta de trabalho;
- binário universal (arm64 + x86_64) só com as Command Line Tools: um swift build por arquitetura (--triple) e lipo -create;
- monta o .app reaproveitando o scripts/build-app.sh (binário pronto por variável de ambiente), com assinatura ad-hoc depois do lipo;
- .dmg simples com o app e um atalho para /Applications, via hdiutil, em dist.noindex/PomoBar-<versão>.dmg, com a versão lida do Info.plist.
Sem fundo personalizado, AppleScript ou create-dmg. Publique com gh release create (pedindo confirmação antes) e coloque no README um link de download com instruções do Gatekeeper.
```

**Aceite:** o `.dmg` monta mostrando o app e o atalho para Aplicativos; o app copiado dele abre e funciona; `lipo -info` mostra as duas arquiteturas; `.dmg` < 5 MB; release publicada e link do README funcionando.
**Commit:** `feat: add dmg release packaging`
