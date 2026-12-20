# DEVLOG: PomoBar

Diário do projeto. Uma entrada por etapa do `PROMPTS.md`. Serve para documentar o aprendizado e como matéria-prima do post no LinkedIn (versão em inglês primeiro, depois em português).

Formato de cada entrada:

```
## Etapa N: título (AAAA-MM-DD)

**O que foi feito:**
**Decisões (e o que foi descartado):**
**O que aprendi:**
**Números:** RAM / CPU / tamanho, quando fizer sentido
**Perrengues:**
```

---

## Etapa pré-código: concepção (2026-12-16)

**O que foi feito:** definição do escopo, stack e documentação inicial.

**Decisões (e o que foi descartado):**
- Swift + SwiftUI com `MenuBarExtra`, nativo. Electron descartado: começa em ~150 MB de RAM, o oposto do objetivo.
- Sem Xcode: só Command Line Tools + Swift Package Manager, escrevendo o código no editor que já uso. Motivo: Mac com pouco disco (~24 GB livres) e pouca RAM.
- Escopo só de timer. Lista de tarefas, estatísticas e nuvem ficaram de fora de propósito.
- Nome PomoBar (Pomodoro + menu bar). Já existem projetos com nomes parecidos (TomoBar, Pomo, PomBar), mas mantive: é projeto de estudo e o nome explica o app. "Pomodoro" é marca registrada do Francesco Cirillo, então a palavra fica só na descrição.
- Tempo calculado a partir de um horário de término, não de um contador decrescente, para não acumular atraso e sobreviver ao Mac dormir.

**O que aprendi:**

**Números:** metas definidas: < 30 MB de RAM, ~0% de CPU pausado, .app < 5 MB, zero dependências.

**Perrengues:**

---

## Etapa 0: verificar o ambiente (2026-12-17)

**O que foi feito:** checagem do ambiente sem instalar nada e sem tocar no código do repo. Pacote Swift descartável criado fora do repositório para testar os frameworks de teste, depois apagado.

- `xcode-select -p`: `/Library/Developer/CommandLineTools` (só Command Line Tools, sem Xcode).
- Swift 6.2.4 (`arm64-apple-macosx26.0`).
- macOS 26.6.2: `MenuBarExtra` (macOS 13+) suportado com folga.

**Decisões (e o que foi descartado):**
- Framework de teste: **Swift Testing** (`import Testing`, `@Test`, `#expect`). XCTest descartado porque não existe sem o Xcode.
- Os testes vão rodar com as flags na linha de comando (provavelmente num `scripts/test.sh` na Etapa 2), não no `Package.swift`. Ver perrengues.
- Plataforma mínima continua macOS 13 para o app. O pacote precisa declarar `platforms: [.macOS(.v13)]` mesmo só para testes: sem isso, o macro `@Test` não compila (`isolation()` exige macOS 10.15+, e o padrão do SwiftPM é mais antigo).

**O que aprendi:**
- As Command Line Tools trazem o `Testing.framework` em `/Library/Developer/CommandLineTools/Library/Developer/Frameworks`, mas o compilador não procura lá por padrão.
- Comando que funciona:
  `swift test -Xswiftc -F -Xswiftc <dir> -Xlinker -F -Xlinker <dir> -Xlinker -rpath -Xlinker <dir>` (com `<dir>` = o caminho acima). `-F` diz onde procurar frameworks; `-rpath` diz onde o binário de teste acha o framework na hora de rodar.
- XCTest e Swift Testing são como xUnit/NUnit para C#: o XCTest é o antigo (classes herdando de `XCTestCase`), o Swift Testing é o novo, baseado em macros, com cara de Jest (`@Test func`, `#expect(a == b)`).

**Números:** nenhum ainda (sem app).

**Perrengues:**
- `import XCTest` e `import Testing` falharam de cara com `no such module`. `--enable-swift-testing` não resolveu.
- O melhor: colocar as flags no `Package.swift` (`unsafeFlags` no alvo de teste) **compila e sai com código 0, mas não roda nenhum teste**, nem um teste que falha de propósito. Um falso positivo silencioso. O motivo: o SwiftPM gera um `runner.swift` para o executável de testes, e as flags do alvo de teste não chegam nele, então ele não liga o Swift Testing. Pelas flags da linha de comando, elas valem para todos os alvos e tudo funciona (código de saída 1 quando um teste falha). Lição: sempre conferir um teste que falha antes de confiar num "passou".
- Aviso inofensivo do linker: o `Testing.framework` foi compilado para macOS 14 e o pacote mira o 13. Como os testes só rodam na minha máquina (macOS 26), tudo bem.

---

## Etapa 1: esqueleto do app na barra de menus (2026-12-17)

**O que foi feito:** `Package.swift` com um alvo executável (macOS 13+, zero dependências), `PomoBarApp.swift` com `@main` e um `MenuBarExtra` mostrando ícone `timer` + `25:00` fixo, menu só com "Sair" (⌘Q). `Resources/Info.plist` com `LSUIElement`, bundle id e versão mínima. `.gitignore` para SPM.

**Decisões (e o que foi descartado):**
- `swift-tools-version: 5.9`, mesmo com o Swift 6.2 instalado. Mantém o modo de linguagem Swift 5, sem as checagens estritas de concorrência do Swift 6, que seriam ruído agora que estou aprendendo o básico. Dá para subir depois.
- Estilo `.menu` em vez de `.window`: menu nativo, mais leve que um popover.
- O `Info.plist` ainda não é usado: com `swift run` não existe bundle `.app`. Ele só entra em jogo na Etapa 5.

**O que aprendi:**
- `@main` é o `static void Main` do Swift. Num `App` do SwiftUI, o `body` declara *cenas* (janelas, menus), e o SwiftUI cuida do loop de eventos.
- `MenuBarExtra` tem dois blocos: o conteúdo do menu e o `label:` (o que fica na barra).
- Um executável solto, sem bundle, já roda sem ícone no Dock: o `lsappinfo` mostra o processo como `BackgroundOnly`.
- `ps` mostra o RSS (~60 MB), que inclui páginas compartilhadas do sistema. O número que vale (e que o Monitor de Atividade mostra) é o *footprint*, lido com `footprint <pid>`.

**Números:** footprint de 15 MB em build debug, CPU 0% parado, binário debug de 85 KB.

**Perrengues:**
- O primeiro `screencapture` falhou por falta da permissão de gravação de tela no terminal. Depois de liberada, a captura veio sem o `25:00`: a barra de menus visível estava no segundo monitor. Capturar todos os displays (`screencapture a.png b.png`) resolveu.

---

## Etapa 2: engine do Pomodoro (2026-12-17)

**O que foi feito:** `PomodoroEngine.swift`, só com `Foundation`: fases (`focus`, `shortBreak`), status (`idle`, `running`, `paused`), `start/pause/reset/skip/tick/remainingTime`, todas recebendo `now: Date`. 11 testes com Swift Testing, rodados por `scripts/test.sh`. Nada ligado na UI ainda.

**Decisões (e o que foi descartado):**
- `struct` em vez de `class`. Em Swift, struct é tipo de valor (copiado na atribuição, como `struct` em C#), e métodos que alteram o estado precisam de `mutating`. Para uma lógica pequena e sem identidade, é o mais simples de testar.
- Durações num `PhaseDurations` com `.standard` (25/5) e injetável pelo `init`. Prepara o modo de debug curto da Etapa 3 sem `if` espalhado no engine.
- `tick(now:)` devolve `EngineEvent?` (opcional, como `T?` em C#): `nil` se nada aconteceu, `.phaseCompleted(fase)` quando uma fase acaba. A UI decide o que fazer com isso (notificar, tocar som).
- `skip()` não conta pomodoro; só o fim natural do foco conta.
- Testes direto no alvo executável com `@testable import PomoBar`, sem criar uma biblioteca separada. Funciona no macOS e mantém a estrutura do ARCHITECTURE.md.

**O que aprendi:**
- Escrevi os testes antes do engine e confirmei que falhavam pelo motivo certo. Depois, para não cair no falso positivo da Etapa 0, quebrei o engine de propósito (`+= 2`) e vi 2 testes falharem antes de desfazer.
- `private(set) var` deixa ler de fora e escrever só de dentro, parecido com `{ get; private set; }` do C#.
- `enum` em Swift pode ter propriedades calculadas (`phase.next`) e valores associados (`.phaseCompleted(Phase)`), bem mais poderoso que enum de C#/TS.

**Números:** 11 testes em ~0,01 s. Build release sem erros.

**Perrengues:**
- Novo erro com Swift Testing sem Xcode: `no such module '_Testing_Foundation'`. Quando um arquivo importa `Testing` e `Foundation` juntos, o Swift carrega sozinho um módulo-ponte ("cross-import overlay"). As Command Line Tools trazem esse framework sem o módulo Swift dentro. Solução: a flag `-Xfrontend -disable-cross-import-overlays` no `scripts/test.sh`. Custo: perdemos as extensões de Foundation do Swift Testing, que não fazem falta aqui.

---

## Etapa 3: countdown ao vivo e controles na barra (2026-12-17)

**O que foi feito:** `TimerViewModel` (ponte entre engine e UI, dono do único `Timer`), `MenuBarLabel` (ícone da fase + `mm:ss`) e `MenuContent` (Iniciar/Pausar/Continuar, Reiniciar, Pular fase, "Pomodoros hoje: N", Sair). `POMOBAR_DEBUG_SHORT=1` deixa foco em 10 s e pausa em 5 s, só no build debug. 3 testes novos para a formatação do tempo (14 no total).

**Decisões (e o que foi descartado):**
- `ObservableObject` + `@Published` em vez de `@Observable`: o `@Observable` exige macOS 14 e o alvo é 13.
- O view model guarda o engine (struct) e copia o estado para propriedades publicadas depois de cada ação. Simples e explícito, sem expor o engine para a UI.
- Timer criado só quando o status vira running e invalidado ao pausar, resetar, pular ou terminar a fase. Parado, não existe nada acordando o processo.
- Timer adicionado ao run loop no modo `.common`. Com o padrão (`scheduledTimer`), ele para de disparar enquanto o menu está aberto, e a barra congelaria.
- Formatação arredonda para cima: no play a barra mostra `25:00` e só passa para `24:59` depois de um segundo inteiro; `00:00` só aparece quando a fase acabou de fato.
- Modo debug curto dentro de `#if DEBUG`. Conferido com `strings`: a string da variável não existe no binário de release.
- Um botão que muda de título (Iniciar / Pausar / Continuar) em vez de dois botões.

**O que aprendi:**
- `@StateObject` cria o objeto uma vez e o mantém vivo; `@ObservedObject` só observa um objeto que outro dono criou. Parecido com a diferença entre dono e referência de um `INotifyPropertyChanged` no C#.
- `@MainActor` marca a classe para rodar na thread principal. O closure do `Timer` não "sabe" disso, então uso `MainActor.assumeIsolated` para dizer ao compilador que ele já roda na main.
- `#if DEBUG` é compilação condicional, como no C#: o `swift build` define `DEBUG`, o `-c release` não.
- No estilo `.menu`, um `Text` vira um item de menu desabilitado, bom para mostrar o contador.

**Números:** footprint de 18 MB (build debug, parado), CPU 0% pausado, conferido no Monitor de Atividade.

**Perrengues:**
- Tentei validar o menu automaticamente (AppleScript e controle de tela), mas o terminal não tem permissão de Acessibilidade. Os critérios de aceite foram conferidos na mão, o que no fim foi mais rápido.

---

## Etapa 4: notificação e som no fim da fase (2026-12-17)

**O que foi feito:** `Notifier.swift`: no fim de cada fase toca o som "Glass" do sistema e manda uma notificação nativa ("Foco concluído" / "Hora da pausa de 5 minutos", "Pausa concluída" / "Bora voltar ao foco"). A permissão é pedida no primeiro play, não ao abrir o app. O `TimerViewModel` chama o `Notifier` quando o `tick` do engine devolve `.phaseCompleted`. 2 testes novos para os textos (16 no total).

**Decisões (e o que foi descartado):**
- Sem bundle identifier (binário solto, `swift run`), o `Notifier` nem chama `UNUserNotificationCenter.current()`: só isso já derruba o app com uma exceção. Ele checa `Bundle.main.bundleIdentifier` antes e, se for `nil`, toca só o som e registra no log.
- O som vem do `NSSound`, não da notificação. Assim ele toca mesmo sem permissão ou sem bundle, e a notificação vai sem som para não tocar duas vezes.
- Delegate `willPresent` devolvendo `.banner`: sem ele, o macOS esconde o banner quando o app está ativo (por exemplo, com o menu aberto).
- Log com `os.Logger` em vez de `print`: aparece no Console.app e no `log stream`, filtrável pelo subsystem.
- Textos fixos como pede a etapa ("pausa de 5 minutos"), mesmo no modo debug curto. Derivar da duração seria mais correto, mas é escopo da 8c (durações configuráveis).

**O que aprendi:**
- O delegate do `UserNotifications` é um protocolo Objective-C, por isso a classe herda de `NSObject`. Os métodos do delegate são `nonisolated` porque o sistema pode chamá-los fora da main thread.
- `lazy var` só calcula o valor no primeiro acesso, como `Lazy<T>` do C#. Aqui ele adia a checagem do bundle até a primeira vez que o `Notifier` é usado.
- `if case .phaseCompleted(let phase) = ...` é o pattern matching do Swift para extrair o valor associado de um enum, parecido com `is` + pattern no C#.

**Números:** footprint subiu de 18 MB para **29 MB** (build debug) depois que o som tocou pela primeira vez, provavelmente o áudio do sistema sendo carregado. Fica colado na meta de 30 MB: medir de novo no `.app` de release na Etapa 5. CPU continua 0% parado.

**Perrengues:**
- O `log stream` falhou com "too many arguments": no zsh, `log` é um comando interno do shell. Rodar `/usr/bin/log` resolveu.
- Notificação de verdade só dá para validar com o `.app` da Etapa 5. Por enquanto, validado o caminho sem bundle: som tocando nas duas fases, linha "Sem bundle identifier" no log e app sem cair.

---

## Etapa 5: empacotar como .app (2026-12-17)

**O que foi feito:** `scripts/build-app.sh` (compila em release, monta `dist/PomoBar.app` com `Contents/MacOS`, `Contents/Resources` e `Info.plist`, assina ad-hoc e imprime o tamanho) e `scripts/install.sh` (roda o build, fecha o PomoBar se estiver aberto e substitui o `/Applications/PomoBar.app`). App aberto pelo Finder, sem ícone no Dock, notificação aparecendo de verdade.

**Decisões (e o que foi descartado):**
- O bundle é recriado do zero a cada build (`rm -rf` antes), para não sobrar arquivo de build antigo.
- O caminho do binário vem de `swift build -c release --show-bin-path`, em vez de fixar `.build/release`, que muda conforme a arquitetura.
- Assinatura ad-hoc (`codesign --sign -`): sem certificado, só para rodar nesta máquina. Notarização e Developer ID ficaram de fora (custam conta paga da Apple e não fazem falta para um projeto de estudo).
- Para testar a notificação sem esperar 25 minutos, montei um bundle de teste fora do repo com o binário de **debug** e abri com `open --env POMOBAR_DEBUG_SHORT=1`. O release continua sem o modo curto, como manda a Etapa 3.

**O que aprendi:**
- Um `.app` é só uma pasta com estrutura fixa. O Finder mostra como um arquivo, mas `ls PomoBar.app/Contents` mostra tudo.
- O linker do Swift já assina ad-hoc os binários arm64 sozinho (por isso o `codesign` avisa "replacing existing signature"). Mesmo assim, o bundle precisa ser assinado como um todo depois de montado, senão a assinatura não cobre o `Info.plist`.
- `lsappinfo` confirma o efeito do `LSUIElement`: o app aparece como `type="UIElement"`, sem Dock e sem menu de app.
- O `os.Logger` esconde valores interpolados como `<private>` por padrão. Para coisas não sensíveis (concedida/negada, mensagem de erro) é preciso marcar `privacy: .public`. Corrigido num commit à parte.

**Números:**
- `.app`: **152 KB** (meta < 5 MB). Binário de release: 141 KB.
- Footprint do `.app` de release parado: **19 MB** (meta < 30 MB). CPU 0% parado.
- Depois de tocar o som (bundle de debug): 27 MB, contra 29 MB do binário solto na Etapa 4. O pulo vem do áudio do sistema carregado na primeira vez. Falta medir o release depois de uma fase completa: fica para os números finais da Etapa 6.

**Perrengues:**
- O `open` de um bundle com o mesmo bundle id do app instalado reaproveita a permissão de notificação já dada: o pedido só aparece uma vez por bundle id.
- Testes do app instalado dependem de clicar no menu, e o terminal não tem permissão de Acessibilidade. Os testes de clique foram manuais.

---

## Investigação: CPU com o timer rodando (2026-12-17)

Entre a Etapa 5 e a 6. Medindo o build de release para a tabela final, a CPU com o timer rodando deu até 76%, muito longe da meta de < 1%.

**O que foi feito:** investigação antes de qualquer correção. `sample` do processo rodando, protótipos descartáveis (fora do repo) comparando APIs, e medições repetidas com `top` em cenários controlados (menu fechado, menu aberto, ciclo completo em modo curto). Nenhuma mudança de código no fim.

**Decisões (e o que foi descartado):**
- Mantive o `MenuBarExtra` do SwiftUI. Um protótipo com `NSStatusItem` (AppKit) gasta ~2% contra ~4%, mas trocar mudaria a arquitetura e o "SwiftUI primeiro" do projeto por 2 pontos percentuais.
- Descartei isolar o menu do texto que muda a cada segundo. A hipótese era que o menu aberto custava caro; medido, o menu aberto custa ~1%, menos que fechado. E com o menu fechado o ganho foi de 4% para 3,6%, dentro do ruído. Sem causa provada, sem mudança.
- Meta de CPU rodando revisada de < 1% para < 5% na SPEC e no README. Parado continua 0%, porque o timer nem existe.

**O que aprendi:**
- Pelo `sample`, o nosso código nem aparece. O custo está no AppKit redesenhando o item da barra como bitmap ("réplica", `NSStatusItem _updateReplicants`), uma vez por monitor (uso dois), e no SwiftUI reavaliando a cena a cada segundo.
- Esse redesenho é o piso do macOS 26: até um item AppKit só com texto, sem ícone, mudando uma vez por segundo, gasta ~1,5%. Largura fixa não muda nada.
- Com o menu aberto o AppKit pula o redesenho da barra (`_updateReplicantsUnlessMenuIsTracking`), por isso o menu aberto sai mais barato.

**Números (release, timer rodando, dois monitores):**

| Cenário | CPU | Memória |
|---|---|---|
| Parado | 0% | 19 MB (antes de abrir o menu) |
| Rodando, menu fechado | ~4% | ~27 MB |
| Rodando, menu aberto | ~1% | ~27 MB |
| Primeiro clique no menu | pico de 12% | sobe de 19 para 28 MB |
| Protótipo AppKit / AppKit só texto | ~2% / ~1,5% | 15 MB |

**Perrengues:**
- Os 76% não se repetiram. Vieram de uma medição com `ps` a cada segundo; com `top`, no mesmo cenário, o máximo foi 12%. Não consegui provar por que o `ps` mostrou aquilo. Lição: medir sempre com a mesma ferramenta e reproduzir antes de acreditar num número.
- Correção da Etapa 4 e da 5: o pulo de memória **não** é o áudio. Ele acontece na primeira vez que o menu abre (o SwiftUI monta o menu), antes de qualquer som. Depois fica estável em ~27 MB, abaixo da meta de 30 MB.
- Um protótipo deu 0% de CPU e quase virou conclusão. Era um teste quebrado: o label nem estava atualizando. Só acreditei no número depois de provar, com um log no `body`, que o label redesenhava a cada segundo.
- O `awk` do macOS (BSD) não tem `strftime`: o primeiro gravador de medições falhou em silêncio no começo de um teste.

---

## Etapa 6: README para o GitHub (2026-12-18)

**O que foi feito:** README em inglês atualizado com o estado real: status "MVP working (v0.1.0)", tabela de metas com uma coluna de números medidos, seção de build e instalação com os comandos dos scripts, como liberar o app no Gatekeeper, comandos de desenvolvimento (modo curto, testes) e como desinstalar. Os comandos do README foram rodados antes do commit.

**Decisões (e o que foi descartado):**
- Screenshot tirado à mão (⌘⇧4) com o menu aberto. Tentei antes capturar só o item do PomoBar pela lista de janelas, mas no macOS 26 o item da barra é desenhado por um processo do sistema e não aparece como janela do app. Descartei capturar a barra inteira: mostraria os outros itens da minha barra.
- Seção do Gatekeeper separa os dois casos. Quem compila pelos scripts não passa pelo Gatekeeper, porque ele só checa arquivos com a marca de quarentena, que o macOS põe em downloads. Quem recebe o `.app` baixado precisa de "Abrir Mesmo Assim" em Ajustes > Privacidade e Segurança, ou de `xattr -dr com.apple.quarantine`.
- A tabela explica por que a meta de CPU rodando mudou de < 1% para < 5%, com link para a investigação no DEVLOG, em vez de só trocar o número.

**O que aprendi:**
- Quarentena é um atributo estendido do arquivo (`com.apple.quarantine`), gravado por quem baixa (navegador, AirDrop). Um `.app` gerado localmente não tem, por isso abre direto mesmo sem notarização.

**Números:** os da tabela do README: 152 KB de `.app`, 19 MB ao abrir e ~27 MB depois do primeiro menu, 0% parado, ~4% rodando com o menu fechado.

**Perrengues:**
- Nenhum novo nesta etapa. O trabalho pesado de medição foi feito na investigação de CPU, entre a Etapa 5 e esta.

---

## Fechamento do MVP: v1.0 (2026-12-18)

**O que foi feito:** versão 1.0.0 no `Info.plist`, status "v1.0 released" no README e as etapas opcionais escolhidas (8b pausa longa, 8d resumo da sessão, 8c durações configuráveis, 8a abrir ao iniciar o Mac) adicionadas ao Progress. Prompt da 8d (nova) escrito no `docs/PROMPTS.md`.

**Decisões (e o que foi descartado):**
- Etapa 7 (post do LinkedIn) adiada de propósito: quero escrever depois de usar o app de verdade por um tempo, com experiência real e não só com o build.
- Ordem das opcionais: primeiro as que mexem no engine (8b, 8d, 8c), por último a independente (8a).
- 8d é nova: uma linha com pomodoros e tempo de foco da sessão. É uma exceção mínima ao "sem estatísticas" da SPEC: só a sessão atual, sem persistência, sem histórico, sem gráfico.
- Atalho global ficou de fora: exige a API Carbon antiga e pouco ensina sobre o resto do app.

**Números:** os do README (Etapa 6).

---

## Etapa 8b: pausa longa (2026-12-18)

**O que foi feito:** fase nova `.longBreak` (15 min) a cada 4 pomodoros concluídos. Ícone `figure.walk` na barra. Notificações com o texto derivado da duração da próxima fase ("Hora da pausa longa de 15 minutos"), o que também acabou com o "5 minutos" fixo da Etapa 4. Modo debug curto ganhou pausa longa de 8 s. 8 testes novos (24 no total). SPEC atualizada.

**Decisões (e o que foi descartado):**
- `Phase.next` saiu. A próxima fase agora depende do contexto (quantos pomodoros, se o foco foi concluído ou pulado), então a decisão foi para dentro do engine, num `advance(focusCompleted:)` privado usado pelo `tick` e pelo `skip`.
- Pular um foco leva sempre à pausa curta, mesmo com o contador em múltiplo de 4. Sem isso, pular o primeiro foco da sessão (contador 0, e 0 % 4 == 0) já daria pausa longa.
- `longBreak` com valor padrão no `PhaseDurations`: o init de dois argumentos continua valendo, e nenhum teste antigo precisou mudar.
- Testes da pausa longa num arquivo próprio (`LongBreakTests.swift`), para o arquivo do engine não crescer demais.

**O que aprendi:**
- O `switch` exaustivo do Swift é uma rede de segurança: ao adicionar `.longBreak` ao enum, o compilador apontou na hora os dois lugares esquecidos (ícone e notificação). Em C# um `switch` sem `default` só dá warning, e em TS só com `never`.
- Uma propriedade com valor padrão numa `struct` vira parâmetro opcional no init gerado automaticamente (memberwise init).

**Números:** 24 testes em ~0,001 s. Sem mudança de CPU ou memória esperada: só um `case` a mais.

**Perrengues:**
- Para conferir os testes novos, quebrei a regra de propósito (`isLongBreakDue = true`): 3 testes falharam, incluindo o do foco pulado. Restaurado, 24 passando.
- Em aberto: a notificação aparece com ícone em branco, porque o app não tem `AppIcon`. Fora do escopo por enquanto.

---

## Etapa 8d: resumo da sessão (2026-12-18)

**O que foi feito:** o engine soma a duração de cada foco concluído (`completedFocusTime`), e a linha "Pomodoros hoje: N" do menu virou "Nesta sessão: 3 pomodoros · 1h 15min de foco". Formatação pura e testável no `TimerViewModel` (`formatFocusTime`, `sessionSummary`). 6 testes novos (30 no total). SPEC e PROMPTS atualizados.

**Decisões (e o que foi descartado):**
- Resumo **da sessão**, sem persistência: zera ao fechar o app. Ontem eu tinha escrito uma 8d diferente, "Resumo do dia", persistida em `UserDefaults` com um tipo `DailyStats` e zerada na virada do dia. Na hora de implementar escolhi a versão da sessão, mais simples e mais coerente com o "sem estatísticas" da SPEC. A versão do dia saiu do PROMPTS e da SPEC. (Na entrada do fechamento do MVP eu chamei a 8d de "nova": na verdade ela já existia, em outra forma.)
- O rótulo antigo dizia "hoje", mas o contador sempre zerou ao fechar o app. "Nesta sessão" é o que ele realmente mede.
- Só foco concluído soma, com a duração cheia do foco. Pular e reiniciar no meio não contam, igual à regra do contador de pomodoros.
- O view model publica a frase pronta (`sessionSummaryText`) em vez do número: a view só mostra texto.
- Abaixo de 1 minuto o tempo aparece em segundos ("20 s"). Só acontece no modo debug curto, mas sem isso o teste manual mostraria "0 min" o tempo todo.

**O que aprendi:**
- Funções `nonisolated static` num tipo `@MainActor` podem ser testadas sem cerimônia: não dependem de estado, nem da thread principal.

**Números:** 30 testes em ~0,001 s.

**Perrengues:**
- Descobri só nesta etapa que havia um commit meu de ontem com outra versão da 8d, e que eu tinha criado uma segunda 8d no PROMPTS sem perceber. Lição: antes de adicionar uma etapa, procurar no arquivo se ela já existe.
- Sabotagem de conferência: fiz o `skip` somar tempo de foco e o teste `skipAndResetDoNotAddFocusTime` falhou, como devia.

---

## Ícone do app (2026-12-18)

**O que foi feito:** o app ganhou ícone. `scripts/make-icon.swift` desenha um tomate com folhas e um mostrador de progresso usando CoreGraphics, renderiza os 10 PNGs do iconset (16 a 1024 px) e chama o `iconutil` para gerar `Resources/AppIcon.icns`. O `build-app.sh` copia o `.icns` para `Contents/Resources/` e o `Info.plist` aponta para ele com `CFBundleIconFile`. Resolve o ícone em branco das notificações, registrado em aberto na etapa 8b.

**Decisões (e o que foi descartado):**
- Gerei uma imagem de referência com IA, mas não usei a PNG direto: ela vinha com fundo cinza fora do squircle (sem transparência) e com o texto "POMOBAR", ilegível em 16 e 32 px. Redesenhei em código, inspirado nela.
- Sem texto no ícone, como recomenda a Apple: o nome já aparece embaixo do ícone no Finder.
- Segui o grid de ícones do macOS (Big Sur em diante): corpo de 824 px dentro de um canvas de 1024, cantos arredondados, sombra embaixo e margem transparente.
- Nos tamanhos abaixo de 64 px as marcações do mostrador somem e o arco fica mais grosso: detalhe fino vira ruído em 16 px.
- O `.icns` gerado é commitado. O build não depende de rodar o script; só quem mudar o desenho roda `swift scripts/make-icon.swift`.

**O que aprendi:**
- Um arquivo `.swift` solto roda como script (`swift arquivo.swift`), com acesso a CoreGraphics e ImageIO, sem entrar no target do SwiftPM. Bom substituto para um script Python com Pillow, sem dependência nenhuma.
- No CoreGraphics a origem fica no canto inferior esquerdo e o y cresce para cima, ao contrário do canvas do HTML.
- Sombra e gradiente não se combinam numa única pintura: desenho a forma com sombra e depois pinto o gradiente por cima com a forma como `clip`.
- `iconutil` é o conversor oficial de `.iconset` (pasta com nomes fixos, `icon_16x16@2x.png` etc.) para `.icns`, e vem nas Command Line Tools.

**Números:** `AppIcon.icns` com ~900 KB (o PNG de 1024 px sozinho tem ~440 KB por causa dos gradientes). O `.app` foi de ~150 KB para 1,0 MB, ainda bem abaixo da meta de 5 MB.

**Perrengues:**
- O Finder guarda cache de ícones: se o ícone antigo (em branco) continuar aparecendo depois de reinstalar, `touch /Applications/PomoBar.app` força a atualização.

---

## Etapa 8c: durações configuráveis (2026-12-19)

**O que foi feito:** o menu ganhou dois submenus, "Foco: 25 min" (25 / 50) e "Pausa: 5 min" (5 / 10), com ✓ na opção atual. A escolha fica salva no `UserDefaults` por um tipo novo, `DurationSettings`. O engine ganhou `updateDurations(_:)` e passou a guardar a duração da fase no momento em que ela começa (`startedPhaseLength`). 9 testes novos (39 no total). SPEC e ARCHITECTURE atualizados.

**Decisões (e o que foi descartado):**
- Fase parada: a duração nova vale na hora. Fase rodando ou pausada: o tempo atual não muda, a nova duração entra na próxima fase. Isso saiu quase de graça, porque o tempo restante já vem do `endDate` (ou do `pausedRemaining`), fixado quando a fase começou.
- O resumo da sessão soma a duração que valia quando o foco começou, não a atual. Sem isso, trocar de 25 para 50 no meio de um foco faria o resumo contar 50 minutos que não aconteceram.
- Opções fixas (25/50 e 5/10) em vez de um campo livre ou de uma janela de preferências: cabe num menu, não exige validação de digitação e mantém o app sem janela.
- A pausa longa continua fixa em 15 min. Um terceiro submenu seria escopo a mais para pouco ganho.
- Preferências num arquivo próprio (`DurationSettings.swift`) para o `TimerViewModel` não passar de ~150 linhas, e para dar para testar com um `UserDefaults(suiteName:)` isolado, sem sujar as preferências reais.
- Valor salvo que não está nas opções (arquivo editado à mão, versão futura) volta para a primeira opção.
- O modo debug curto continua tendo prioridade sobre o que está salvo.

**O que aprendi:**
- `UserDefaults` é o `localStorage` do macOS: chave/valor por app, guardado num plist em `~/Library/Preferences/<bundle id>.plist`, e dá para ler do terminal com `defaults read com.douglasjtds.pomobar`.
- `didSet` é um observador de propriedade (como um setter com efeito colateral em C#). Ele **não** dispara durante o `init`, então carregar o valor salvo no `init` não regrava o mesmo valor.
- Um `Toggle` dentro de um `Menu` vira item com ✓ no menu nativo. Para usar como "opção única", o `Binding` é montado na mão: o `get` compara com o valor atual e o `set` ignora o booleano e só aplica a escolha.

**Números:** 39 testes em ~0,01 s. `.app` com ~1,0 MB (o ícone domina o tamanho).

**Perrengues:**
- O bundle de teste usa o mesmo bundle id do app instalado. Abrir com `open` acabou subindo os dois e apareceram dois timers na barra. Encerrei o instalado e segui só com o de teste. O efeito colateral é que os dois dividem as preferências: o que escolho no de teste aparece no instalado.
- Sabotagem de conferência: fiz o `tick` somar `durations.focus` em vez de `startedPhaseLength`, e o teste que troca a duração no meio do foco falhou, como devia.

---

## Etapa 8a: abrir ao iniciar o Mac (2026-12-19)

**O que foi feito:** item "Abrir ao iniciar o Mac" no menu, com ✓ quando ligado. `LaunchAtLogin.swift` é uma camada fina sobre o `SMAppService.mainApp` (`register()` / `unregister()`). Se o sistema pede aprovação, o item vira "(aprovar nos Ajustes…)" e abre a tela de Itens de Início. Sem bundle (`swift run`), o item fica desabilitado. 4 testes novos (43 no total). SPEC e ARCHITECTURE atualizados. Com isso as etapas opcionais acabaram.

**Decisões (e o que foi descartado):**
- O estado não vai para o `UserDefaults`: o sistema já guarda e é a fonte da verdade, e o usuário pode desligar pelos Ajustes. Uma cópia própria ficaria dessincronizada.
- O status é relido a cada abertura do menu, ouvindo `NSMenu.didBeginTrackingNotification` (o app só tem um menu), e depois de cada clique. Ler dentro do `Binding` seria mais simples, mas o corpo do menu é recalculado a cada segundo com o timer rodando, e cada leitura é uma consulta ao sistema.
- O `LaunchAtLogin` é um objeto separado do `TimerViewModel`: não tem nada a ver com o timer, e o view model continua abaixo de 150 linhas.
- Descartado o jeito antigo (helper app embutido + `SMLoginItemSetEnabled`, ou `LSSharedFileList`): obsoleto desde o macOS 13.
- A conversão de status do sistema para estado do menu é uma função pura (`state(for:hasBundle:)`); é o único pedaço testável sem mexer nos itens de início reais da máquina.

**O que aprendi:**
- `SMAppService` (macOS 13+) registra o próprio app como item de início em uma linha, sem helper. O status tem quatro valores: `enabled`, `notRegistered`, `requiresApproval` e `notFound`.
- O item guarda o **caminho** do app: ligar a partir do `dist/` faria o login abrir a cópia de dentro do repositório. Por isso o teste foi feito com o app instalado em `/Applications`.
- Limitação da assinatura ad-hoc: cada build gera uma assinatura nova (não existe um Team ID estável). Depois de reinstalar, o macOS pode tratar o app como outro item, pedir para religar ou repetir o aviso "Item de segundo plano adicionado". Com um certificado de Developer ID isso não aconteceria.
- `@ViewBuilder` deixa uma propriedade computada devolver views diferentes num `if/else`, sem precisar de `AnyView`.

**Números:** 43 testes em ~0,01 s. `.app` com 1,1 MB.

**Perrengues:**
- O `install.sh` encerra o PomoBar que estiver aberto. Desta vez era a cópia do `dist/` usada no teste da 8c, e precisei confirmar antes de fechar, porque um foco em andamento se perderia.
- Sabotagem de conferência: troquei `.enabled` por `.disabled` na conversão, e o teste `enabledStatusIsEnabled` falhou, como devia.

---

## Ajuste: três PomoBar no Spotlight (2026-12-19)

**O que foi feito:** o `build-app.sh` agora gera o app em `dist.noindex/` em vez de `dist/`. O `install.sh`, o `.gitignore`, o README e o ARCHITECTURE acompanharam a troca.

**Por quê:** a busca por "pomo" no Spotlight mostrava três `PomoBar.app`: o instalado em `/Applications`, o do `dist/` e um que sobrou de um teste numa pasta temporária. O Spotlight indexa qualquer `.app` que encontra e o Launch Services registra cada bundle que já foi aberto, então toda cópia de build vira resultado de busca.

**Decisões:** pastas terminadas em `.noindex` ficam fora do índice do Spotlight, e isso resolveu com uma linha. Descartei apagar o `dist/` no fim do `install.sh`, porque às vezes quero rodar a cópia do build sem instalar. Também descartei o arquivo `.metadata_never_index`, que as versões recentes do macOS deixaram de respeitar.

**Aprendido:** o `lsregister -dump` lista todos os bundles que o Launch Services conhece (foi assim que achei a cópia escondida em `/private/tmp`), e o `lsregister -u <caminho>` tira um deles do registro.

---

## Etapa 8e: idioma do sistema + v1.1.0 (2026-12-19)

**O que foi feito:** o app agora segue o idioma do macOS. Com o sistema em pt-BR, aparece em português; em qualquer outro idioma, em inglês. Os textos do código passaram para inglês e viraram chaves de tradução: os literais do SwiftUI (`Button("Reset")`) já funcionam assim, e os textos montados em código (resumo da sessão, notificações) usam `String(localized:)`. As traduções ficam em `Resources/en.lproj` e `Resources/pt-BR.lproj`, e o `build-app.sh` copia as duas pastas para dentro do `.app`. O `Info.plist` declara `CFBundleDevelopmentRegion = en` e `CFBundleLocalizations = [en, pt-BR]`. Os testes conferem os textos nos dois idiomas (44 no total). A versão foi para 1.1.0, que também junta as etapas 8a a 8d, lançadas depois da 1.0.

**Decisões (e o que foi descartado):**
- Inglês como base e fallback: é o padrão da Apple, quem não fala português entende, e o código fica todo em inglês.
- A chave é o próprio texto em inglês, e não um identificador como `menu.reset`. Se faltar tradução, aparece um texto legível, e quem lê o código entende o que vai aparecer na tela.
- Descartado o `resources:` do SwiftPM (`Bundle.module`). Ele gera um `PomoBar_PomoBar.bundle` que teria de ficar na raiz do `.app`, fora de `Contents/`, e isso quebra a assinatura. Copiar as `.lproj` direto para `Contents/Resources/` é uma linha de shell.
- Descartado o String Catalog (`.xcstrings`), o formato novo da Apple: compilar exige o `xcstringstool`, que vem com o Xcode.
- As funções que montam texto recebem `bundle` e `locale` com padrão `.main`/`.current`. Nos testes não existe `.app`, então eles abrem a pasta `.lproj` do repositório como um `Bundle`.
- Versão 1.1.0 (minor no semver): funcionalidade nova, nada quebra. O `CFBundleVersion` foi de 1 para 2.

**O que aprendi:**
- `.lproj` é uma pasta por idioma, como os `.resx` por cultura no .NET. O macOS escolhe a pasta cruzando os idiomas preferidos do usuário com a lista do `Info.plist`.
- Um literal com interpolação vira uma chave com especificador de formato: `"Focus: \(n) min"` é procurado como `"Focus: %lld min"`.
- O plural fica no `.stringsdict`, não no código. Pegadinha: no português, a regra "one" do CLDR vale para 0 **e** 1, então sem uma chave `zero` explícita o menu mostraria "0 pomodoro".
- Dá para forçar o idioma de um app sem mexer no sistema: `PomoBar -AppleLanguages '(pt-BR)'`.

**Números:** `.app` com 1,1 MB (as duas `.lproj` somam 12 KB). 20 MB de memória (`phys_footprint`) logo ao abrir, igual a antes. 44 testes em ~0,01 s.

**Perrengues:**
- O meu Mac está em `en-BR` (inglês com região Brasil), então depois de instalar a 1.1.0 o PomoBar passa a aparecer em inglês para mim. É o comportamento certo: o que conta é o idioma, não a região. Para conferir o português sem mexer no sistema, rodei o app com `-AppleLanguages '(pt-BR)'`.
- O `swift run` continua mostrando o texto em inglês (sem `.app` não há `.lproj`), e no plural cai em "1 pomodoros". Só acontece fora do bundle, e o caminho normal de uso é o `.app`.

---

## Etapa 9: download por `.dmg` numa release do GitHub (2026-12-19)

**O que foi feito:** `scripts/package-release.sh [ref]` gera `dist.noindex/PomoBar-<versão>.dmg` com o app universal (Apple Silicon + Intel) e um atalho para Aplicativos. O `build-app.sh` ganhou duas variáveis opcionais, `PREBUILT_BIN` e `APP_DIR`, para o empacotamento reaproveitar a montagem do `.app` em vez de duplicar. O README ganhou um link de download no topo e uma seção "Install" para quem não programa, e a antiga "Build and install" virou "Build from source". A release v1.1.0 é publicada com `gh release create`, depois do merge no `main`.

**Decisões (e o que foi descartado):**
- `.dmg` simples, em vez de `.zip`: é o formato que quem usa Mac já conhece (abre, arrasta para Aplicativos). Descartei também o `.dmg` com imagem de fundo e seta: exige AppleScript no Finder na hora de gerar (frágil) ou o `create-dmg`, que é dependência de terceiros.
- Gerar a partir de um commit, não da pasta de trabalho: `git archive <ref>` numa pasta temporária. Assim, uma mudança pela metade, minha ou de outra sessão, nunca vai parar num download público. Se a árvore estiver suja, o script avisa e segue com o commit.
- O script roda o `build-app.sh` **da cópia exportada**, então o empacotamento também é o do commit. O efeito colateral é que um commit antigo, de antes do `PREBUILT_BIN`, montaria um app só arm64 em outro lugar. Por isso o script confere no fim que o `.app` saiu com as duas arquiteturas e falha com uma mensagem clara.
- A versão vem do `CFBundleShortVersionString` (lido com `PlistBuddy`), nunca escrita à mão no script. Ficou 1.1.0, a mesma da 8e: a release só publica o que já estava pronto.
- A tag aponta para o `main`, depois do merge, para o download bater com o código que o README mostra.

**O que aprendi:**
- `swift build --arch arm64 --arch x86_64` **não funciona** só com as Command Line Tools: o SwiftPM entrega o build multi-arquitetura para o `xcbuild`, que só vem com o Xcode (`error: xcbuild executable ... does not exist`). Compilar uma vez por arquitetura com `--triple <arch>-apple-macosx13.0` funciona, e o `lipo -create` junta os dois num binário "fat", que é só um arquivo com as duas versões e um índice na frente. O macOS escolhe a fatia certa na hora de abrir.
- A assinatura ad-hoc tem que vir **depois** do `lipo`: assinar e depois juntar invalidaria a assinatura.
- Um `.dmg` é só uma imagem de disco. `hdiutil create -srcfolder` copia uma pasta para dentro dela, e o atalho `ln -s /Applications` é o que faz a janela virar "arraste para instalar". `UDZO` é o formato compactado e só de leitura.
- Neste macOS, o `hdiutil create` e o `hdiutil attach` já imprimem um aviso de obsoleto e sugerem `diskutil image create`. Mantive o `hdiutil`, porque ainda funciona e existe em todas as versões do macOS que o app suporta. Fica de olho para o dia em que parar.
- Gatekeeper na prática: marquei uma cópia com o atributo `com.apple.quarantine` (o que o navegador faz em todo download) e o `spctl -a -vv` respondeu `rejected`. Sem a marca, a mesma cópia abre normalmente. É por isso que quem compila não vê o aviso e quem baixa vê.

**Números:**
- Binário: arm64 com 192 KB, x86_64 com 162 KB, universal com 372 KB (um pouco mais que a soma, porque o `lipo` alinha cada fatia em páginas de memória).
- `.app` universal: 1,3 MB (antes 1,1 MB só arm64). `.dmg`: 1,3 MB, porque o ícone, que já é PNG compactado, domina o tamanho e não encolhe mais.
- Footprint do app aberto a partir do `.dmg`: 19 MB, igual ao build local.
- 44 testes passando.

**Perrengues:**
- Não tenho Mac Intel. A parte x86_64 está confirmada só pelo `lipo -archs`, e não por ter rodado numa máquina Intel.
- Daqui não consegui tirar print da tela (a sessão não tem permissão de gravação de tela), então conferi o app do `.dmg` pelo processo e pela memória. O menu e a notificação ficaram para conferir na instalação real.
- Sabotagem de conferência: rodei o script contra o commit anterior, cujo `build-app.sh` ainda não conhecia o `PREBUILT_BIN`. Na primeira versão do script, o erro saiu cru (`lipo: can't open input file`), porque o script antigo também ignorava o `APP_DIR`. Melhorei a checagem, e agora ele explica o que aconteceu.
