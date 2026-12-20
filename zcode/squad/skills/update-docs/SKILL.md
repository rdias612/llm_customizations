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
    J -- "NECESSITA AJUSTES" --> K["SendMessage para doc-writer"]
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
1. Inicie `TodoWrite` com as 3 fases do pipeline (Diagnóstico, Redação e Revisão) e atualize-o a cada transição.
2. Verifique se o diretório `doc_review/` existe na raiz do projeto. Caso não exista, crie-o.
3. Identifique o escopo solicitado pelo usuário:
   - **Geral**: Sincronização ampla de `README.md` e pasta `docs/`.
   - **Delta/Git**: Sincronização focada nas últimas alterações não commitadas ou commits recentes.
   - **Específico**: Módulo, arquivo ou endpoint indicado pelo usuário (ex.: `docs/auth.md`).

---

### Passo 2: Fase 1 — Diagnóstico de Padrão e Fatos do Código (`project-explorer`)
Invoque `Agent`:
- `subagent_type`: `"project-explorer"`
- `description`: `"Documentation & Code Explorer"`

- `Prompt`:
  > "Explore o repositório focando na demanda de documentação: `<escopo_do_usuario>`.
  >
  > Siga rigorosamente a hierarquia de precedência:
  > 1. **Nível 1 (Supremo)**: Regras em `AGENTS.md`, `CLAUDE.md` ou `design.md` supercedem qualquer convenção preexistente na documentação.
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

Guarde o `agentId` do `project-explorer`.

---

### Passo 3: Fase 2 — Redação e Atualização (`doc-writer`)
Invoque `Agent`:
- `subagent_type`: `"doc-writer"`
- `description`: `"Technical Writer"`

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

Guarde o `agentId` do `doc-writer` para o caso de revisões.

---

### Passo 4: Fase 3 — Auditoria Estrita e Feedback Loop (`doc-reviewer`)
Invoque `Agent`:
- `subagent_type`: `"doc-reviewer"`
- `description`: `"Documentation Auditor"`

- `Prompt`:
  > "Audite as alterações de documentação realizadas pelo `doc-writer`.
  > Leia `doc_review/doc_spec.md` e `doc_review/changes_summary.md`. Inspecione o git diff dos arquivos alterados (`git --no-pager diff -- <arquivos_alterados>`) e arquivos novos.
  >
  > Valide os 3 eixos:
  > - **Eixo 1 (Precedência & Estilo)**: Aderência estrita a `AGENTS.md`/`design.md` e ao estilo do projeto.
  > - **Eixo 2 (Factualidade Técnica)**: Verifique se cada comando, tipo, flag ou rota documentada realmente existe no código-fonte (sem alucinações).
  > - **Eixo 3 (DX & Anti-Slop)**: Sem introduções vazias, sem placeholders nem marcas de pendência, sintaxe Mermaid correta e links válidos.
  >
  > Grave o parecer detalhado em `doc_review/review_report.md` e responda com `[VEREDITO: APROVADO]` ou `[VEREDITO: NECESSITA AJUSTES]` com lista numerada de correções (`arquivo:linha`)."

Guarde o `agentId` do `doc-reviewer`.

#### Ciclo de Ajustes (Se `NECESSITA AJUSTES`):
1. Repasse as correções apontadas para o `doc-writer` existente via `SendMessage(to=<doc_writer_id>, message=...)`.
2. Após o ajuste, solicite a reavaliação do `doc-reviewer` existente via `SendMessage(to=<doc_reviewer_id>, message="Verifique as correções aplicadas nos arquivos de documentação e emita o novo veredito.")`.
3. Limite de até 2 iterações. Caso persista desacordo, chame `AskUserQuestion` expondo a divergência com links clicáveis (caminhos absolutos) para decisão manual do usuário.

---

### Passo 5: Conclusão, Apresentação e Limpeza Opcional (`AskUserQuestion` no Mesmo Turno)
Assim que receber `[VEREDITO: APROVADO]`, execute **no mesmo turno de chamadas de ferramentas** `TodoWrite` (todas `completed`) e `AskUserQuestion`:
1. No texto dessa mesma resposta (**sem encerrar o texto com pergunta aberta**), apresente:
   - Resumo executivo objetivo das alterações realizadas.
   - Tabela dos arquivos de documentação criados ou modificados com links clicáveis (caminhos absolutos).
   - Links clicáveis para os artefatos da auditoria em `doc_review/`:
     - [`doc_spec.md`](<workspace_path>/doc_review/doc_spec.md) (Diagnóstico e Contrato)
     - [`changes_summary.md`](<workspace_path>/doc_review/changes_summary.md) (Resumo das Modificações)
     - [`review_report.md`](<workspace_path>/doc_review/review_report.md) (Parecer da Auditoria Aprovado)
2. Na **mesma resposta**, chame `AskUserQuestion` para decidir o destino dos artefatos temporários de auditoria:
   - `"Remover diretório temporário doc_review/ agora (Recommended)"` (se escolhido, remova `doc_review/` via `Bash`)
   - `"Manter doc_review/ no workspace para consulta"`

## Convenções de Ferramentas do ZCode (obrigatórias)
- **Subagentes**: dispare via `Agent` com `subagent_type: "<nome>"`, `description` curto (3–5 palavras) e `prompt`. Vários `Agent` no mesmo bloco de chamadas rodam em paralelo. Subagentes rodam em segundo plano: após disparar, encerre o turno e aguarde a notificação de conclusão (não faça polling nem invente resultados). Eles encerram sozinhos ao concluir — não existe comando de encerramento.
- **Continuar um subagente** (loop de ajustes / re-revisão de delta): `SendMessage` com `to: "<agentId>"` (o id retornado pelo `Agent`) e `message: "..."`. Não crie um subagente novo para revisar um delta.
- **`AskUserQuestion`**: de 1 a 4 perguntas por chamada, cada uma com 2 a 4 opções `{label, description}` (máximo 4); opção recomendada em primeiro lugar, com o sufixo `(Recommended)` no `label`. Use `multiSelect: true` para seleção múltipla. Invoque-a **no mesmo bloco de chamadas** que conclui a fase (`Write`/`Edit`), nunca em um turno só de texto, e nunca termine o texto com pergunta aberta.
- **Progresso**: use `TodoWrite` (um único item `in_progress` por vez) nas fases do fluxo.
- **Ferramentas de arquivo**: `Read` (com `offset`/`limit` para trechos), `Write` (sobrescreve o arquivo), `Edit` (substituição exata de texto) e `Bash` (comandos; aguarde o resultado em primeiro plano quando dele depender). Links clicáveis: caminhos absolutos em Markdown (`[nome](/caminho/absoluto)`).
