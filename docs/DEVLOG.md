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
