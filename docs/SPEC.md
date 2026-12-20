# SPEC: PomoBar

## Problema

O autor usa o Focus To Do no celular como timer Pomodoro, mas quer parar de depender do celular enquanto trabalha no Mac. Precisa ver o tempo restante sem trocar de janela.

## Solução

Um app de barra de menus que mostra o countdown do Pomodoro sempre visível, por cima de qualquer janela, gastando o mínimo possível de recursos.

## Funcionalidades do MVP

### Ciclo Pomodoro

- Fase de **foco**: 25 minutos (ou 50, escolhido no menu).
- Fase de **pausa**: 5 minutos (ou 10, escolhido no menu).
- Fase de **pausa longa**: 15 minutos, fixa, a cada 4 pomodoros concluídos (no lugar da pausa curta).
- Os ciclos alternam: foco, pausa, foco, pausa... e a cada 4 focos concluídos, foco, pausa longa.
- Pular um foco leva sempre à pausa curta: só foco concluído conta para a pausa longa.
- Ao fim de uma fase, a próxima fica pronta, mas **não começa sozinha** (o usuário dá play). Ver "Decisões em aberto".

### Barra de menus

- Mostra o tempo restante no formato `mm:ss` (ex.: `24:13`).
- Mostra um indicador da fase atual (um símbolo SF Symbol diferente para foco, pausa e pausa longa).
- Quando parado no início, mostra o tempo cheio da fase (ex.: `25:00`).
- Fonte monoespaçada nos dígitos, para o texto não "pular" a cada segundo.

### Menu (ao clicar no item da barra)

- **Play / Pause** (um único botão que alterna).
- **Reset**: volta a fase atual ao tempo cheio, parado.
- **Pular fase**: vai direto para a próxima fase.
- Submenus **Foco** (25 / 50 min) e **Pausa** (5 / 10 min), com marca na opção atual. A escolha fica salva entre aberturas do app. Com a fase parada, a duração nova vale na hora; com o timer rodando ou pausado, vale a partir da próxima fase.
- Resumo da sessão numa linha: "Nesta sessão: 3 pomodoros · 1h 15min de foco". Conta só focos concluídos (pular e reiniciar não somam) e zera ao fechar o app.
- **Abrir ao iniciar o Mac**: liga ou desliga o item de início (`SMAppService`). O estado fica no próprio sistema (Ajustes > Geral > Itens de Início), não no app. Se o macOS pedir aprovação, o item abre os Ajustes. Rodando sem bundle (`swift run`), fica desabilitado.
- **Sair**.

### Fim de fase

- Notificação nativa do macOS ("Foco concluído, hora da pausa de 5 minutos" ou "...da pausa longa de 15 minutos" / "Pausa concluída, bora voltar ao foco"). A duração no texto vem da fase seguinte.
- Um som curto do sistema.

### Comportamento geral

- Sem ícone no Dock e sem janela principal (`LSUIElement`).
- Idioma: segue o idioma do macOS. Português do Brasil quando o sistema está em pt-BR; inglês em qualquer outro idioma (inglês é a base e o fallback). Os textos acima estão em português; em inglês ficam "Skip Phase", "This session: 3 pomodoros · 1h 15min focused", "Focus complete" etc.
- O tempo continua correto se o Mac dormir ou se o app ficar em segundo plano.

## Distribuição

- Um `.dmg` simples (o app e um atalho para Aplicativos) anexado a uma release do GitHub, com binário universal (Apple Silicon e Intel).
- Sem notarização: o app é assinado ad-hoc, e quem baixa precisa liberar no Gatekeeper uma vez. O README explica como.
- Quem preferir continua podendo compilar pelo código-fonte.

## Fora do escopo (não implementar)

- Lista de tarefas ou projetos.
- Estatísticas, histórico, gráficos. A única exceção é a linha de resumo da sessão no menu: sem persistência, sem dias anteriores.
- Contas, login, sincronização, nuvem.
- Sons customizados, temas, música ambiente.
- Versão para iOS, Windows ou Linux.
- Distribuição na Mac App Store.

## Possíveis evoluções (só depois do MVP, e só se pedido)

- Atalho de teclado global para play/pause.
- Opção de iniciar a próxima fase automaticamente.

## Decisões em aberto

- Auto-start da próxima fase: começar manual (padrão atual) ou automático?
- Versão mínima do macOS: 13 Ventura está assumida; confirmar a versão do Mac do autor.

## Critérios de qualidade

| Métrica | Meta |
|---|---|
| RAM em uso | < 30 MB |
| CPU pausado | ~0% |
| CPU rodando | < 5% em média (o próprio macOS gasta ~1,5% para redesenhar um item da barra que muda a cada segundo; ver DEVLOG) |
| Tamanho do .app | < 5 MB |
| Dependências externas | 0 |
