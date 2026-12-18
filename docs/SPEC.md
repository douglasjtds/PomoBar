# SPEC: PomoBar

## Problema

O autor usa o Focus To Do no celular como timer Pomodoro, mas quer parar de depender do celular enquanto trabalha no Mac. Precisa ver o tempo restante sem trocar de janela.

## Solução

Um app de barra de menus que mostra o countdown do Pomodoro sempre visível, por cima de qualquer janela, gastando o mínimo possível de recursos.

## Funcionalidades do MVP

### Ciclo Pomodoro

- Fase de **foco**: 25 minutos.
- Fase de **pausa**: 5 minutos.
- Fase de **pausa longa**: 15 minutos, a cada 4 pomodoros concluídos (no lugar da pausa curta).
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
- Contador de pomodoros concluídos na sessão atual (reseta ao fechar o app).
- **Sair**.

### Fim de fase

- Notificação nativa do macOS ("Foco concluído, hora da pausa de 5 minutos" ou "...da pausa longa de 15 minutos" / "Pausa concluída, bora voltar ao foco"). A duração no texto vem da fase seguinte.
- Um som curto do sistema.

### Comportamento geral

- Sem ícone no Dock e sem janela principal (`LSUIElement`).
- O tempo continua correto se o Mac dormir ou se o app ficar em segundo plano.

## Fora do escopo (não implementar)

- Lista de tarefas ou projetos.
- Estatísticas, histórico de dias anteriores, gráficos (a única exceção é o resumo do dia, ver abaixo).
- Contas, login, sincronização, nuvem.
- Sons customizados, temas, música ambiente.
- Versão para iOS, Windows ou Linux.
- Distribuição na Mac App Store.

## Possíveis evoluções (só depois do MVP, e só se pedido)

- Durações configuráveis.
- Iniciar automaticamente com o macOS (login item).
- Atalho de teclado global para play/pause.
- Opção de iniciar a próxima fase automaticamente.
- Resumo do dia: tempo total de foco ao lado do contador de pomodoros ("Pomodoros hoje: 2 · 50 min"), persistido só para o dia atual e zerado na virada do dia. Sem histórico.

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
