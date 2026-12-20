---
name: idea-orchestrator
description: >-
  Use esta skill quando o usuário solicitar explorar um projeto (existente ou do zero),
  mapear oportunidades e propor novas ideias de funcionalidades com curadoria e roadmap.
---

# Orquestrador de Exploração e Ideação (`idea-orchestrator`)

Esta skill coordena um pipeline híbrido (Diagnóstico $\rightarrow$ Ideação Divergente em Trio Paralelo $\rightarrow$ Curadoria & Scorecard) usando arquivos dedicados no diretório `ideation/` na raiz do projeto (*Blackboard*), suporte nativo a projetos *Brownfield* (código existente) e *Greenfield* (projetos do zero), ancoragem em evidências de código (`arquivo:linha`) e relatório consolidado em `ideation/`.

```mermaid
flowchart TD
    A["Demanda de Ideação (Brownfield ou Greenfield)"] --> B["Fase 1: project-explorer"]
    B -->|"Grava diagnóstico e evidências"| C["ideation/01-diagnostico.md"]
    C --> D1["Fase 2A: feature-ideator (Produto & UX)"]
    C --> D2["Fase 2B: feature-ideator (Arquitetura & Performance)"]
    C --> D3["Fase 2C: feature-ideator (DX & Extensibilidade)"]
    D1 --> E1["ideation/02a-propostas-produto.md"]
    D2 --> E2["ideation/02b-propostas-arquitetura.md"]
    D3 --> E3["ideation/02c-propostas-dx.md"]
    E1 & E2 & E3 --> F["Fase 3: feature-evaluator"]
    F -->|"Scorecard, Refinamento e Roadmap"| G["ideation/03-curadoria-roadmap.md"]
    G --> H["Relatório Consolidado (ideation/00-resumo.md) + Resumo no Chat"]
``

---

## Princípios e Arquitetura *Blackboard*

1. **Diretório Dedicado `ideation/` (Zero Condição de Corrida)**:
   - Cada subagente grava seu próprio arquivo dentro de `ideation/`, eliminando o risco de um agente sobrescrever ou corromper a seção escrita por outro:
     - `ideation/01-diagnostico.md`: Ficha técnica, restrições do `AGENTS.md`, lacunas e oportunidades latentes (`arquivo:linha`).
     - `ideation/02a-propostas-produto.md`: 3 a 4 propostas de Core Domain & Valor de Produto (`[PROD-01]` a `[PROD-04]`).
     - `ideation/02b-propostas-arquitetura.md`: 3 a 4 propostas de Performance, Resiliência & Segurança (`[ARCH-01]` a `[ARCH-04]`).
     - `ideation/02c-propostas-dx.md`: 3 a 4 propostas de Operabilidade, DX & Extensibilidade (`[DX-01]` a `[DX-04]`).
     - `ideation/03-curadoria-roadmap.md`: Relatório executivo consolidado com Scorecard, Ideias Aprovadas/Sintéticas, Descartes Justificados, Matriz de Priorização e Roadmap em Mermaid.
2. **Suporte Dual: *Brownfield* (Repositório Existente) vs. *Greenfield* (Projeto do Zero)**:
   - **Modo Brownfield**: Quando já há código no repositório, exige ancoragem estrita em módulos, símbolos e referências `caminho/arquivo.ext:Lxx`.
   - **Modo Greenfield**: Quando o repositório é novo/vazio ou o usuário pede ideias para conceber um projeto do zero, mapeia o domínio, público-alvo, stack desejada e arquitetura de referência (fazendo 1 pergunta rápida via `AskUserQuestion` apenas se o pedido inicial for vago demais).
3. **Orquestração Paralela por Fase**:
   - Use `TodoWrite` (Diagnóstico $\rightarrow$ Ideação em Trio $\rightarrow$ Curadoria & Roadmap) em paralelo ao iniciar cada fase.
   - Na Fase 2 (trio paralelo de `feature-ideator`), dispare os 3 subagentes via `Agent` no mesmo bloco de chamadas e aguarde as 3 notificações de conclusão.
   - **Transparência Obrigatória (Relatório Consolidado)**:
   - Ao concluir a Fase 3, gere obrigatoriamente `ideation/00-resumo.md` (navegação + conteúdo integral da curadoria) e apresente-o no chat com link clicável.

---

## Fluxo de Execução

### Passo 1: Triagem de Modo (*Brownfield* vs. *Greenfield*) e Preparação
1. Verifique rapidamente a raiz do workspace e o pedido do usuário:
   - **Brownfield**: Existe código-fonte no repositório.
   - **Greenfield**: Diretório vazio/inicial ou solicitação explícita de ideias para criar um projeto novo. (Se o usuário não tiver especificado domínio ou stack mínima para o projeto novo, faça uma única chamada a `AskUserQuestion` para alinhar o objetivo antes de iniciar).
2. Defina os caminhos do Blackboard no diretório `ideation/`:
   - `<diag_file>`: `ideation/01-diagnostico.md`
   - `<prod_file>`: `ideation/02a-propostas-produto.md`
   - `<arch_file>`: `ideation/02b-propostas-arquitetura.md`
   - `<dx_file>`: `ideation/02c-propostas-dx.md`
   - `<eval_file>`: `ideation/03-curadoria-roadmap.md`

---

### Passo 2: Fase 1 — Diagnóstico e Mapeamento de Oportunidades (`project-explorer`)
Invoque `Agent`:
- `subagent_type`: `"project-explorer"`
- `description`: `"Project Explorer & Opportunity Mapper"`

- `Prompt`:
  > "Explore este repositório (ou o briefing do projeto/escopo solicitado pelo usuário: `<escopo_do_usuario>`) seguindo suas diretrizes para o `idea-orchestrator` (Modo Brownfield se houver código, ou Modo Greenfield se for projeto do zero).
  >
  > Inspecione `README.md`, `AGENTS.md`/`CLAUDE.md`, configurações, árvore de módulos e sinais latentes no código (comentários de pendência todo/fixme, contratos subutilizados, pontos de acoplamento ou extensibilidade) com referências `arquivo:linha`.
  >
  > Grave o diagnóstico completo diretamente em `<diag_file>` estruturado nas 2 camadas (1. Ficha Técnica Arquitetural e Restrições do `AGENTS.md`; 2. Estado Atual, Dores, Lacunas e Oportunidades Latentes) com no máximo 90 linhas. Retorne apenas um resumo de até 10 linhas."


---

### Passo 3: Fase 2 — Ideação Divergente Concorrente em 3 Eixos (`feature-ideator` x3)
Em um **único turno**, dispare simultaneamente **3 instâncias** de `feature-ideator`, cada uma dedicada a um eixo ortogonal e gravando em seu próprio arquivo:

#### Subagente 2A — Eixo 1: Core Domain & Valor de Produto
- `subagent_type`: `"feature-ideator"`
- `description`: `"Feature Ideator - Produto & Domínio"`

- `Prompt`:
  > "Leia o diagnóstico do projeto em `<diag_file>`. Atue exclusivamente na lente do **Eixo 1 — Core Domain & Valor de Produto**.
  > Gere de 3 a 4 propostas técnicas concretas e de alto valor (`[PROD-01]` a `[PROD-04]`) seguindo sua estrutura canônica obrigatória (Problema & Dor Real, Funcionamento & Ponto de Integração com `arquivo:linha`/símbolos reais, e Estimativa de Escopo `P/M/G`).
  > Grave suas propostas em `<prod_file>` e retorne apenas os IDs e títulos gerados."

#### Subagente 2B — Eixo 2: Performance, Resiliência & Segurança
- `subagent_type`: `"feature-ideator"`
- `description`: `"Feature Ideator - Arquitetura & Performance"`

- `Prompt`:
  > "Leia o diagnóstico do projeto em `<diag_file>`. Atue exclusivamente na lente do **Eixo 2 — Performance, Resiliência & Segurança**.
  > Gere de 3 a 4 propostas técnicas concretas (`[ARCH-01]` a `[ARCH-04]`) focadas em otimização, prevenção de falhas, cache, concorrência e robustez de contratos, seguindo sua estrutura canônica obrigatória (Problema & Dor Real, Funcionamento & Ponto de Integração com `arquivo:linha`/símbolos reais, e Estimativa de Escopo `P/M/G`).
  > Grave suas propostas em `<arch_file>` e retorne apenas os IDs e títulos gerados."

#### Subagente 2C — Eixo 3: Operabilidade, DX & Extensibilidade
- `subagent_type`: `"feature-ideator"`
- `description`: `"Feature Ideator - DX & Extensibilidade"`

- `Prompt`:
  > "Leia o diagnóstico do projeto em `<diag_file>`. Atue exclusivamente na lente do **Eixo 3 — Operabilidade, DX & Extensibilidade**.
  > Gere de 3 a 4 propostas técnicas concretas (`[DX-01]` a `[DX-04]`) focadas em automação de fluxo, plugins/CLI, observabilidade, testabilidade e ergonomia de manutenção, seguindo sua estrutura canônica obrigatória (Problema & Dor Real, Funcionamento & Ponto de Integração com `arquivo:linha`/símbolos reais, e Estimativa de Escopo `P/M/G`).
  > Grave suas propostas em `<dx_file>` e retorne apenas os IDs e títulos gerados."


---

### Passo 4: Fase 3 — Curadoria Crítica, Scorecard e Roadmap (`feature-evaluator`)
Após a conclusão dos 3 ideadores, invoque `Agent`:
- `subagent_type`: `"feature-evaluator"`
- `description`: `"Feature Evaluator & Tech Lead"`

- `Prompt`:
  > "Leia o diagnóstico em `<diag_file>` e os 3 arquivos de propostas gerados (`<prod_file>`, `<arch_file>` e `<dx_file>`).
  > Avalie criticamente todas as propostas contra a arquitetura real do projeto e o `AGENTS.md` seguindo suas diretrizes de Tech Lead (KISS/YAGNI, verificação de encaixe nos módulos reais e filtro rigoroso anti-bloat).
  >
  > Grave o relatório consolidado completo em `<eval_file>` contendo:
  > - **Seção 1: Síntese do Diagnóstico**
  > - **Seção 2: Scorecard Global das Propostas** (Tabela com ID, Eixo, Impacto 1-5, Esforço P/M/G, Risco, Aderência e Veredito)
  > - **Seção 3: Ideias Aprovadas, Refinadas e Sintéticas (`[SYNT-XX]`)** com ponto de integração (`arquivo:linha`)
  > - **Seção 4: Descartes Fundamentados**
  > - **Seção 5: Matriz de Priorização (*Quick Wins*, *Médio Prazo*, *Estratégicas*) e Roadmap em Mermaid**
  >
  > Retorne apenas o resumo executivo final (máx. 15 linhas)."


---

### Passo 5: Geração do Relatório Consolidado e Handoff Acoplado (`Write` + `AskUserQuestion` no Mesmo Turno)

> **Regra Inegociável de Acoplamento**: Assim que ler `<eval_file>` (`ideation/03-curadoria-roadmap.md`), execute `Write` (`ideation/00-resumo.md`), `TodoWrite` (marcando todas as fases como `completed`) e `AskUserQuestion` **juntos no mesmo turno de chamadas de ferramentas**. **Nunca** grave o relatório sozinho para re-resumir tudo em um turno de texto separado.

1. **`Write` — Relatório Consolidado**:
   - Crie `ideation/00-resumo.md` com:
     - Título: *Relatório de Ideação, Scorecard e Roadmap de Funcionalidades*
   - No topo do relatório, inclua o bloco de navegação para os arquivos gerados no repositório:
     ```markdown
     > **Artefatos do Blackboard em `ideation/`**:
     > - [01-diagnostico.md](<workspace_path>/ideation/01-diagnostico.md) — Diagnóstico arquitetural, lacunas e oportunidades
     > - [02a-propostas-produto.md](<workspace_path>/ideation/02a-propostas-produto.md) — Propostas de Core Domain & Produto (`[PROD]`)
     > - [02b-propostas-arquitetura.md](<workspace_path>/ideation/02b-propostas-arquitetura.md) — Propostas de Performance, Resiliência & Segurança (`[ARCH]`)
     > - [02c-propostas-dx.md](<workspace_path>/ideation/02c-propostas-dx.md) — Propostas de Operabilidade, DX & Extensibilidade (`[DX]`)
     > - [03-curadoria-roadmap.md](<workspace_path>/ideation/03-curadoria-roadmap.md) — Scorecard, Curadoria Técnica e Roadmap Final
     ``
   - Seguido pelo conteúdo integral de `ideation/03-curadoria-roadmap.md`.

2. **Resumo Executivo Enxuto + `AskUserQuestion` no Mesmo Turno**:
   - No texto dessa mesma resposta (máx. 4–6 linhas, **sem re-resumir o relatório e sem terminar com pergunta aberta**), apresente apenas o balanço (`X aprovadas | Y descartadas | Z sintéticas`), os **Quick Wins** e links clicáveis (caminhos absolutos) para `ideation/`.
   - Invoque **no mesmo turno** `AskUserQuestion` oferecendo os próximos passos (incluindo os IDs/títulos curtos dos Quick Wins recomendados nas opções quando houver):
     - `"Especificar o principal Quick Win aprovado com sparring (Recommended)"`
     - `"Gerar plano técnico direto para uma ideia aprovada (plan-designer)"`
     - `"Apenas manter o relatório e roadmap salvos em ideation/"`

## Convenções de Ferramentas do ZCode (obrigatórias)
- **Subagentes**: dispare via `Agent` com `subagent_type: "<nome>"`, `description` curto (3–5 palavras) e `prompt`. Vários `Agent` no mesmo bloco de chamadas rodam em paralelo. Subagentes rodam em segundo plano: após disparar, encerre o turno e aguarde a notificação de conclusão (não faça polling nem invente resultados). Eles encerram sozinhos ao concluir — não existe comando de encerramento.
- **Continuar um subagente** (loop de ajustes / re-revisão de delta): `SendMessage` com `to: "<agentId>"` (o id retornado pelo `Agent`) e `message: "..."`. Não crie um subagente novo para revisar um delta.
- **`AskUserQuestion`**: de 1 a 4 perguntas por chamada, cada uma com 2 a 4 opções `{label, description}` (máximo 4); opção recomendada em primeiro lugar, com o sufixo `(Recommended)` no `label`. Use `multiSelect: true` para seleção múltipla. Invoque-a **no mesmo bloco de chamadas** que conclui a fase (`Write`/`Edit`), nunca em um turno só de texto, e nunca termine o texto com pergunta aberta.
- **Progresso**: use `TodoWrite` (um único item `in_progress` por vez) nas fases do fluxo.
- **Ferramentas de arquivo**: `Read` (com `offset`/`limit` para trechos), `Write` (sobrescreve o arquivo), `Edit` (substituição exata de texto) e `Bash` (comandos; aguarde o resultado em primeiro plano quando dele depender). Links clicáveis: caminhos absolutos em Markdown (`[nome](/caminho/absoluto)`).
