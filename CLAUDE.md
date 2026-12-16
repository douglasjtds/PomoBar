# CLAUDE.md

Guia para a IA que vai trabalhar neste repositório. Leia isto antes de qualquer tarefa.

## O que é o projeto

Um timer Pomodoro nativo para macOS que vive só na barra de menus (perto do relógio). Sem janela principal, sem ícone no Dock. Mostra o tempo restante sempre visível, com play, pause e reset.

Projeto open source e "build to learn": o objetivo também é aprender Swift e o ecossistema nativo da Apple. Prefira soluções simples e explicáveis a soluções espertas.

Nome: **PomoBar**.

Documentos de referência (todos em `docs/`):

- `docs/SPEC.md`: o que o app faz e o que ele NÃO faz.
- `docs/ARCHITECTURE.md`: como o código é organizado e por quê.
- `docs/PROMPTS.md`: as etapas de implementação, uma por vez.
- `docs/DEVLOG.md`: diário de decisões e aprendizados, matéria-prima para um post no LinkedIn.

O projeto também é vitrine para vagas internacionais: o README e o código precisam estar apresentáveis para recrutadores e devs gringos.

## Restrições inegociáveis

1. **Leveza acima de tudo.** O Mac do autor tem pouca RAM e pouco disco.
   - Meta de RAM: abaixo de 30 MB em uso normal.
   - Meta de CPU: praticamente 0% quando pausado; picos mínimos com o timer rodando.
   - Meta de tamanho do `.app`: abaixo de 5 MB.
   - Nenhuma dependência externa (sem pacotes de terceiros no `Package.swift`).
2. **Sem Xcode.** O projeto é construído só com as Command Line Tools da Apple, via Swift Package Manager (`swift build`) e scripts shell. Nunca crie `.xcodeproj` nem dependa do Xcode.
3. **Apenas macOS.** Sem código multiplataforma, sem `#if os(iOS)`.
4. **Escopo fechado.** Só timer. Nada de lista de tarefas, estatísticas, contas, sincronização ou nuvem. Se algo não está no `docs/SPEC.md`, pergunte antes de implementar.

## Stack

- Swift 5.9+ e SwiftUI, com `MenuBarExtra` (requer macOS 13 Ventura ou superior).
- AppKit só quando SwiftUI não resolver.
- `UserNotifications` para avisar o fim de cada fase.
- Swift Package Manager, alvo executável.

## Convenções de código

- Todo identificador em inglês (tipos, funções, variáveis, arquivos de código).
- Comentários e documentação `.md` podem ser em português.
- Lógica do timer separada da UI (ver `docs/ARCHITECTURE.md`), para ser testável.
- Nada de `Timer` disparando mais de uma vez por segundo. O tempo restante é calculado a partir de uma data de término, não decrementando um contador (evita drift e funciona após o Mac dormir).
- Código curto e legível. Se um arquivo passar de ~150 linhas, considere dividir.

## Commits

- Mensagens em inglês, seguindo Conventional Commits (`feat:`, `fix:`, `chore:`, `docs:`, `refactor:`).
- Nunca adicionar "Generated with Claude Code", trailers `Co-Authored-By` ou links de sessão.
- Um commit por etapa concluída do `docs/PROMPTS.md`, no mínimo.

## Como trabalhar

- Siga as etapas do `docs/PROMPTS.md` em ordem. Não adiante etapas.
- Ao fim de cada etapa: compile (`swift build`), rode o app, confirme os critérios de aceite da etapa, adicione uma entrada no `docs/DEVLOG.md`, atualize o progresso no `README.md` e só então faça o commit.
- Atualizar o progresso no README significa: marcar a etapa concluída com `[x]` e a data (AAAA-MM-DD), mover o marcador *(current)* para a próxima etapa e atualizar a etapa atual na linha de **Status** no topo. Ao concluir todas as etapas do MVP, trocar o status para "v1.0 released" (ou equivalente) e remover o *(current)*.
- A entrada do DEVLOG registra: o que foi feito, decisões tomadas (e alternativas descartadas), o que foi aprendido de Swift/macOS e números medidos (RAM, CPU, tamanho). Curta, honesta, sem marketing. Inclua problemas e erros: eles rendem as melhores histórias.
- Se encontrar uma decisão que muda o escopo ou a arquitetura, pare e pergunte.
- Explique brevemente conceitos novos de Swift/macOS quando aparecerem: o autor vem de TypeScript e C# e está aprendendo.
