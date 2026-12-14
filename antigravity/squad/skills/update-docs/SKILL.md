---
name: update-docs
description: >-
  Use esta skill quando o usuário solicitar criar, atualizar, sincronizar ou auditar
  a documentação técnica (README.md, docs/, guias de API ou docstrings) contra o
  código-fonte real e as diretrizes do projeto.
---

# Update Docs (Sincronização e Auditoria de Documentação)

Esta skill coordena um pipeline em 3 etapas com escrita em disco (*Blackboard*) no diretório temporário `doc_review/` na raiz do projeto, garantindo fidelidade estrita ao código (*Ground Truth*), respeito absoluto às regras locais (`AGENTS.md` / `design.md`) e zero *AI slop*.

```mermaid
flowchart TD
    A["Demanda de Documentação"] --> B["Criar pasta doc_review/"]
    B --> C["Fase 1: project-explorer"]
    C -->|"Grava diagnóstico, precedência e fatos"| D["doc_review/doc_spec.md"]
    D --> E["Fase 2: doc-writer"]
    E -->|"Atualiza arquivos de produção"| F["README.md / docs/"]
    E -->|"Registra resumo"| G["doc_review/changes_summary.md"]
    F & G --> H["Fase 3: doc-reviewer"]
    H -->|"Grava auditoria completa"| I["doc_review/review_report.md"]
    H --> J{"Veredito?"}
    J -- "NECESSITA AJUSTES" --> K["send_message para doc-writer"]
    K --> E
    J -- "APROVADO" --> L["Finalização & Links clicáveis"]
```

---

## Diretório Temporário de Sessão (`doc_review/`)

Todos os artefatos intermediários trocados entre os agentes residem obrigatoriamente na pasta `doc_review/` na raiz do projeto:
- `doc_review/doc_spec.md`: Diagnóstico completo contendo o Contrato de Estilo & Precedência, a Verdade do Código (*Ground Truth*) e o Plano Cirúrgico de Documentação.
- `doc_review/changes_summary.md`: Lista de arquivos de documentação alterados e resumo do que foi editado.
- `doc_review/review_report.md`: Parecer da auditoria e validações dos 3 eixos técnicos.

---

## Fluxo de Execução

### Passo 1: Inicialização do Diretório `doc_review/` e Progresso na UI
1. Inicie `update_steps` com as 3 fases do pipeline (Diagnóstico, Redação e Revisão) e atualize `update_focus` a cada transição.
2. Verifique se o diretório `doc_review/` existe na raiz do projeto. Caso não exista, crie-o.
3. Identifique o escopo solicitado pelo usuário:
   - **Geral**: Sincronização ampla de `README.md` e pasta `docs/`.
   - **Delta/Git**: Sincronização focada nas últimas alterações não commitadas ou commits recentes.
   - **Específico**: Módulo, arquivo ou endpoint indicado pelo usuário (ex.: `docs/auth.md`).

---

### Passo 2: Fase 1 — Diagnóstico de Padrão e Fatos do Código (`project-explorer`)
Invoque `invoke_subagent`:
- `TypeName`: `"project-explorer"`
- `Role`: `"Documentation & Code Explorer"`
- `Workspace`: `"inherit"`
- `Prompt`:
  > "Explore o repositório focando na demanda de documentação: `<escopo_do_usuario>`.
  >
  > Siga rigorosamente a hierarquia de precedência:
  > 1. **Nível 1 (Supremo)**: Regras em `AGENTS.md`, `GEMINI.md` ou `design.md` supercedem qualquer convenção preexistente na documentação.
  > 2. **Nível 2 (Padrão Existente)**: Idioma, convenção de títulos, profundidade e estilo dos arquivos de documentação já presentes no projeto.
  > 3. **Nível 3 (Fallback)**: Boas práticas de DX e documentação enxuta.
  >
  > Mapeie a Verdade do Código (*Ground Truth*): inspecione os arquivos-fonte reais (assinaturas de funções, tipos, comandos de CLI, flags, endpoints, variáveis de ambiente ou alterações recentes do git).
  >
  > Crie e grave o arquivo `doc_review/doc_spec.md` estruturado em:
  > - **Seção 1: Contrato de Estilo e Regras de Precedência** (regras do AGENTS.md, idioma, tom e formatação).
  > - **Seção 2: Fatos Técnicos do Código (*Ground Truth*) e Deltas** (comandos, rotas, flags e tipos reais).
  > - **Seção 3: Plano Cirúrgico de Documentação** (lista de arquivos-alvo e escopo das alterações).
  >
  > Mantenha o arquivo com até 100 linhas e retorne ao Orquestrador apenas um resumo de até 10 linhas confirmando a gravação."

Guarde o retorno e encerre o `project-explorer` com `manage_subagents(Action="kill")`.

---

### Passo 3: Fase 2 — Redação e Atualização (`doc-writer`)
Invoque `invoke_subagent`:
- `TypeName`: `"doc-writer"`
- `Role`: `"Technical Writer"`
- `Workspace`: `"inherit"`
- `Prompt`:
  > "Leia a especificação em `doc_review/doc_spec.md`. Atualize ou crie cirurgicamente os arquivos de documentação do projeto indicados no Plano de Documentação (Seção 3).
  >
  > Diretrizes inegociáveis:
  > 1. Siga estritamente o Contrato de Estilo e as regras de precedência da Seção 1.
  > 2. Utilize exclusivamente os fatos técnicos e contratos reais da Seção 2 (nunca invente flags, parâmetros ou rotas).
  > 3. Zero AI Slop: seja direto ao ponto, priorize tabelas, snippets funcionais e clareza didática.
  > 4. Edite via ferramentas nativas de manipulação de arquivo.
  >
  > Ao finalizar, registre a lista de arquivos alterados e um resumo conciso das mudanças diretamente no arquivo `doc_review/changes_summary.md`. Retorne ao Orquestrador apenas um resumo de até 10 linhas confirmando a execução."

Guarde o `conversationId` do `doc-writer` para o caso de revisões.

---

### Passo 4: Fase 3 — Auditoria Estrita e Feedback Loop (`doc-reviewer`)
Invoque `invoke_subagent`:
- `TypeName`: `"doc-reviewer"`
- `Role`: `"Documentation Auditor"`
- `Workspace`: `"inherit"`
- `Prompt`:
  > "Audite as alterações de documentação realizadas pelo `doc-writer`.
  > Leia `doc_review/doc_spec.md` e `doc_review/changes_summary.md`. Inspecione o git diff dos arquivos alterados (`git --no-pager diff -- <arquivos_alterados>`) e arquivos novos.
  >
  > Valide os 3 eixos:
  > - **Eixo 1 (Precedência & Estilo)**: Aderência estrita a `AGENTS.md`/`design.md` e ao estilo do projeto.
  > - **Eixo 2 (Factualidade Técnica)**: Verifique se cada comando, tipo, flag ou rota documentada realmente existe no código-fonte (sem alucinações).
  > - **Eixo 3 (DX & Anti-Slop)**: Sem introduções vazias, sem placeholders (`TODO`), sintaxe Mermaid correta e links válidos.
  >
  > Grave o parecer detalhado em `doc_review/review_report.md` e responda com `[VEREDITO: APROVADO]` ou `[VEREDITO: NECESSITA AJUSTES]` com lista numerada de correções (`arquivo:linha`)."

Guarde o `conversationId` do `doc-reviewer`.

#### Ciclo de Ajustes (Se `NECESSITA AJUSTES`):
1. Repasse as correções apontadas para o `doc-writer` existente via `send_message(Recipient=<doc_writer_id>, Message=...)`.
2. Após o ajuste, solicite a reavaliação do `doc-reviewer` existente via `send_message(Recipient=<doc_reviewer_id>, Message="Verifique as correções aplicadas nos arquivos de documentação e emita o novo veredito.")`.
3. Limite de até 2 iterações. Caso persista desacordo, execute **no mesmo turno** `manage_subagents(Action="kill_all")` e `ask_question` expondo a divergência com links clicáveis `file:///` para decisão manual do usuário.

---

### Passo 5: Conclusão, Apresentação e Limpeza Opcional (`kill_all` + `ask_question` no Mesmo Turno)
Assim que receber `[VEREDITO: APROVADO]`, execute **no mesmo turno de `tool_calls`** `manage_subagents(Action="kill_all")`, `update_steps` (todas `done`) e `ask_question`:
1. No texto dessa mesma resposta (**sem encerrar o texto com pergunta aberta**), apresente:
   - Resumo executivo objetivo das alterações realizadas.
   - Tabela dos arquivos de documentação criados ou modificados com links clicáveis `file:///`.
   - Links clicáveis para os artefatos da auditoria em `doc_review/`:
     - [`doc_spec.md`](file:///<workspace_path>/doc_review/doc_spec.md) (Diagnóstico e Contrato)
     - [`changes_summary.md`](file:///<workspace_path>/doc_review/changes_summary.md) (Resumo das Modificações)
     - [`review_report.md`](file:///<workspace_path>/doc_review/review_report.md) (Parecer da Auditoria Aprovado)
2. Na **mesma resposta**, chame `ask_question` para decidir o destino dos artefatos temporários de auditoria:
   - `"(Recommended) Remover diretório temporário doc_review/ agora"` (se escolhido, remova `doc_review/` via `run_command` com `WaitMsBeforeAsync: 10000`)
   - `"Manter doc_review/ no workspace para consulta"`
