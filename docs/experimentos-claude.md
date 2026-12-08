# Experimentos de uso do Claude Code

Registro das mudanças feitas para reduzir consumo e melhorar o trabalho com o Claude Code, com a linha de base de cada uma e o critério para manter ou retirar. Revisão marcada para **2026-12-15**.

## Como medir

Todas as métricas saem das transcrições locais (só contagens, nenhum conteúdo):

```bash
# medianas por sessão num período, filtrando o cwd por regex
claude-usage-backfill --metrics 2026-11-16 2026-12-15 'siga|3gjor1d6'

# uma linha por sessão (calls, reads, tokens, custo, tempo)
claude-usage --sessions siga

# skills, subagentes, MCP e ferramentas registrados pelo hook
claude-usage
```

`cache lido por turno` é o melhor indicador do tamanho do contexto: é o que cada turno relê do cache. Filtros de projeto: os worktrees do Paseo do SIGA ficam em `~/.paseo/worktrees/3gjor1d6/`, os do memora em `33wvtbnk/`.

## Linha de base (2026-10-16 a 2026-11-15)

| Filtro | Sessões | Turnos | Calls | Bash | Reads | Cache lido por turno | Cache lido total |
| :- | -: | -: | -: | -: | -: | -: | -: |
| todos | 129 | 56 | 27 | 23 | 0 | 95,1 mil | 8.558 M |
| `siga\|3gjor1d6` | 115 | 61 | 30 | 26 | 1 | 100,3 mil | 7.367 M |
| `caso-zero` | 1 | 2.942 | 1.557 | 1.072 | 80 | 321,9 mil | 947 M |
| `memora\|33wvtbnk` | 1 | 555 | 240 | 139 | 6 | 256,7 mil | 143 M |

Valores de turnos, calls, bash e reads são medianas por sessão. Em `caso-zero` e `memora` há uma sessão só, então não servem como linha de base estatística.

## Experimentos

### 1. Monitoramento local (`claude-usage`)
- **O que é:** hook `PostToolUse`/`PostToolUseFailure` em `/etc/claude-code/managed-settings.d/50-claude-usage.json`, que grava só identificadores em `~/.local/share/claude-usage/tools.jsonl`. Ativo desde 2026-10-30.
- **Manter se:** for usado para decidir os outros itens desta lista.
- **Retirar:** remover `./modules/claude-usage.nix` do `configuration.nix`.

### 2. `AGENTS.md` do SIGA com `docs/agents` sob demanda
- **O que é:** branch `chore/agents-md-lazy-docs` (commit `d327de46c`, worktree `~/projects/siga-agents-lean`). Contexto fixo por sessão cai de ~130 KB para ~15 KB.
- **Estado:** aguardando PR e merge. A medição só começa depois do merge.
- **Previsão:** cache lido por turno no SIGA cair de ~100 mil para ~70 mil (−29 mil tokens).
- **Manter se:** a queda aparecer e os PRs continuarem passando no `qa-review` sem regras de `docs/agents` esquecidas.
- **Retirar se:** a qualidade cair. Basta reverter o commit.

### 3. Poda de skills
- **O que é:** `deploying-to-cloud`, `paseo-plugin`, `paseo-loop`, `paseo-committee` e `paseo-advisor` movidas para `~/.claude/skills-removidas-20261115/`.
- **Manter se:** nenhuma delas fizer falta (`claude-usage` não mostra tentativa de uso) e o Paseo não as reinstalar.
- **Retirar:** mover a pasta de volta para `~/.claude/skills/`.

### 4. `CLAUDE.md` em `caso-zero` e `memora`
- **O que é:** branches `chore/claude-md` (caso-zero) e `chore/claude-md-contexto` (memora), já no GitHub.
- **Manter se:** as sessões nesses projetos tiverem menos exploração (calls e bash por sessão) que a linha de base. Com poucas sessões, a avaliação é qualitativa.

### 5. Notas de progresso (`progresso` + `claude-notes`)
- **O que é:** skill `progresso`, CLI `claude-notes` e hook `SessionStart` (drop-in `51-claude-notes.json`). Notas em `~/.local/share/claude-notes/<repo>/<branch>.md`.
- **Medir:** quantas vezes a skill foi usada (`claude-usage`, Skills), quantas notas existem (`claude-notes list`), e se sessões que retomam uma tarefa com notas têm menos calls que a linha de base.
- **Manter se:** for usada pelo menos algumas vezes por semana e as sessões retomadas explorarem menos.
- **Retirar se:** ninguém usar. Tirar o `home.file` da skill no `home.nix` e o drop-in `51-claude-notes.json` do módulo.
- **Situação em 2026-12-06:** nenhuma invocação e nenhuma nota salva (`~/.local/share/claude-notes/` nem existe).

### 6. Plugins fora do escopo global
- **O que é:** em 2026-12-06, `mattpocock-skills` desinstalado (plugin e marketplace) e `floorplan` desabilitado em `enabledPlugins` do `~/.claude/settings.json`, ainda instalado.
- **Por quê:** na listagem de skills de uma sessão de 2026-12-06, de 10.320 caracteres, o `mattpocock-skills` ocupava 2.513 e o `floorplan` 956 (built-ins 6.129, pessoais 723). Em 5 semanas foram 2 usos do primeiro, os dois no memora, e 1 do segundo, no dia da instalação. O plugin é tudo ou nada: no 2.1.287 o `skillOverrides` ignora skills de plugin.
- **Junto:** no mesmo dia entrou `skillListingMaxDescChars = 300` (`modules/claude-code.nix`), que também encurta a listagem. Se alguma skill parar de disparar sozinha, suspeite dele primeiro.
- **Medir:** o `skillUsage` do `~/.claude.json` conta invocações do modelo e comandos digitados, com a data do último uso (`claude-usage` mostra). A listagem antes/depois sai do `/context`.
- **Manter se:** nenhuma das skills fizer falta.
- **Retirar:** `/plugin marketplace add mattpocock/skills` e `/plugin install mattpocock-skills@mattpocock` (ou `--scope project` para um projeto só); `floorplan` volta com `claude plugin enable floorplan@floorplan`.

### 7. Modos e skills de terceiros, testados no uso
- **O que é:** desde 2026-12-06, quatro plugins de "modo" ligados juntos (`superpowers` 6.1.0 do marketplace oficial, `ponytail` 5.3.3 com `ledger` e `sendNames` desligados, `caveman` 5.1.0 só o plugin, sem a CLI/proxy, e `i-have-adhd` 0.5.0 sempre ligado via `~/.claude/.i-have-adhd-always`), mais 7 skills fixadas em `home/claude/skills.nix`: `diagnosing-bugs`, `grilling` e `retro` (mattpocock), `doubt-driven-development` e `deprecation-and-migration` (addyosmani), `blast-radius` e `create-verification-skill` (pstack).
- **Custo:** `claude plugin details` estima ~8,6 mil tokens fixos por sessão para os quatro plugins, mais o que o `caveman` e o `ponytail` injetam a cada prompt e em cada subagente.
- **Atenção na revisão de 2026-12-15:** a partir de 2026-12-06 o "cache lido por turno" sobe por causa deste item. Compare os itens 2 a 5 só com dados até 2026-12-05.
- **Avaliação:** no uso, sem critério numérico. Para desligar um modo: `claude plugin disable <plugin>`; para o `i-have-adhd` sair do sempre ligado: apagar `~/.claude/.i-have-adhd-always`. As skills saem tirando a linha do `home/claude/skills.nix`.

## Decisões

| Data | Experimento | Decisão | Motivo |
| :- | :- | :- | :- |
| | | | |
