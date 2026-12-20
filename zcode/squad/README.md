# Squad Plugin para ZCode (v1.25.0)

Port do plugin `squad` (originalmente escrito para Gemini/Antigravity) para o ZCode. Fornece uma suíte enxuta, otimizada em consumo de contexto e velocidade, para o ciclo de desenvolvimento com subagentes.

## O que faz

| Skill | Uso | Subagentes |
| :--- | :--- | :--- |
| `sparring` | Entrevista para amadurecer ideias (telas, fluxos, mudanças complexas), compara 3 caminhos (no chat ou via trio) e gera `spec/<funcionalidade>.md` | `divergent-generator` |
| `plan-designer` | Converte pedido ou spec em plano de 3 a 6 etapas (`plans/<slug>.md`) com intervalos de linhas exatos; *Fast-Track* para micro-tarefas | `code-implementer`, `code-reviewer` |
| `plan-debater` | Red Team vs. Blue Team com Árbitro em `discussao/<slug>/`; aplica as críticas aceitas ao plano | `plan-red-team`, `plan-blue-team`, `plan-referee` |
| `plan-executor` | Executa o plano etapa a etapa: `code-implementer` → *Express Track* (≤ 30 linhas) ou `code-reviewer` → commit atômico → *Gatekeeper* de build | `code-implementer`, `code-reviewer` |
| `idea-orchestrator` | Diagnóstico → ideação em trio (produto, arquitetura, DX) → curadoria com scorecard e roadmap em `ideation/` | `project-explorer`, `feature-ideator`, `feature-evaluator` |
| `find-code-slop` | Auditoria *search-first* de code slop (dead code, *test slop*, *escape hatches*, comentários redundantes) e limpeza delegada | `code-slop-auditor`, `code-implementer` |
| `audit-system-design` | Diagnóstico *read-only* de duplicação, coordenação repetida, contratos frágeis e coesão | `system-design-auditor` |
| `update-docs` | Sincroniza e audita documentação técnica contra o código via `doc_review/` | `project-explorer`, `doc-writer`, `doc-reviewer` |
| `concept-trio` | 3 protótipos concorrentes: mockups HTML, decks, propostas de documentação ou conceitos livres | `ui-prototyper`, `slide-designer`, `doc-prototyper`, `concept-generator` |
| `divergent-trio` | 3 abordagens técnicas divergentes materializadas em arquivos, com tabela de trade-offs | `divergent-generator` |
| `project-scaffold` | Inicializa projeto/módulo a partir de templates (Clean Architecture, Modular Monolith, Minimal) | — |
| `guided-refactor` | Mapeia superfície pública, valida baseline de testes e gera plano de refatoração | — |

## Ciclo de vida

```mermaid
flowchart TD
    S0[Ideia / Pedido complexo] --> S1[sparring]
    S1 --> S2[spec/funcionalidade.md]
    S2 --> B[plan-designer]
    A[Demanda direta] --> B
    B --> C[plans/slug.md]
    C --> D{Debater o plano?}
    D -->|Sim| E[plan-debater: Red Team → Blue Team → Árbitro]
    E --> C
    D -->|Não| J[plan-executor]
    J --> K[Etapa pendente]
    K --> L[code-implementer]
    L --> T{Diff ≤ 30 linhas?}
    T -->|Sim| P[Express Track + commit]
    T -->|Não| M[code-reviewer]
    M -->|Ajustes| L
    M -->|Aprovado| P
    P --> Q{Mais etapas?}
    Q -->|Sim| K
    Q -->|Não| R[Build global + resumo de PR]
```

## Estrutura do pacote

- `.zcode-plugin/plugin.json`: manifesto do plugin.
- `skills/`: as 12 skills (`<nome>/SKILL.md`), com `resources/` e `templates/` de apoio.
- `agents/`: os 17 subagentes, cada um com ferramentas explícitas no frontmatter.

## Diferenças em relação à versão Gemini

A tradução manteve o comportamento, mas alguns mecanismos do Antigravity não existem no ZCode e foram adaptados:

- **Ferramentas**: `ask_question` → `AskUserQuestion`; `invoke_subagent` → `Agent`; `send_message` → `SendMessage`; `update_steps` → `TodoWrite`; `write_file`/`edit_file`/`read_file`/`run_command` → `Write`/`Edit`/`Read`/`Bash`.
- **Encerramento de subagentes**: o ZCode não tem `manage_subagents(kill)`. Os subagentes rodam em segundo plano, notificam o orquestrador ao concluir e terminam sozinhos; as instruções de `kill` foram removidas.
- **Artefatos de UI**: não existe `ArtifactMetadata`/`UserFacing`. `plan-debater` e `idea-orchestrator` gravam um relatório consolidado em Markdown no workspace (`discussao/<slug>/00-relatorio.md` e `ideation/00-resumo.md`).
- **Limpeza do `discussao/`**: como o relatório passa a viver no próprio diretório, a remoção dos intermediários virou uma opção explícita do handoff (antes era automática).
- **`AskUserQuestion`**: aceita no máximo 4 opções por pergunta. `sparring` e `divergent-trio` tinham 5 e foram reorganizados; a opção recomendada leva o sufixo `(Recommended)` no label.
- **`rules/AGENTS.md`**: não é um componente de plugin no ZCode. O roteamento está nas descrições das skills e as invariantes (isolamento do orquestrador, acoplamento da pergunta com a gravação, progresso via `TodoWrite`) entram em cada skill, na seção *Convenções de Ferramentas do ZCode*.
- **`GEMINI.md`**: as referências passam a citar `AGENTS.md` / `CLAUDE.md`.
- **Criação de issue**: usa apenas a CLI `gh` (o fluxo não depende mais do MCP `issue_write`).
- Subagentes ganham `Glob` e `Grep` na lista de ferramentas para buscas dirigidas.

## Uso

Em uma nova tarefa, selecione a skill desejada no seletor do composer e descreva o pedido. Exemplos:

- *"Vamos refinar uma ideia de funcionalidade nova usando sparring"*
- *"Crie um plano técnico para <funcionalidade> usando plan-designer"*
- *"Debate o plano em plans/<slug>.md usando plan-debater"*
- *"Execute as etapas pendentes de plans/<slug>.md usando plan-executor"*
- *"Audite o código de <diretório> em busca de code slop com find-code-slop"*
