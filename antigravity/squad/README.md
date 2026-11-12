# Squad Plugin (v1.16.0)

Plugin para Antigravity que fornece uma suíte enxuta e otimizada em consumo de contexto e velocidade para o ciclo de desenvolvimento com subagentes:

1. **Design de Planos e Triagem Adaptativa (`plan-designer`)**: Analisa requisitos e contratos reais no código via busca nativa (`grep_search` / `find_by_name`) registrando o intervalo exato de linhas (`arquivo#Linicio-Lfim`). Em demandas padrão, decompõe a solução em **3 a 6 etapas coesas** com verificação adaptativa (`plans/<slug>.md`); em micro-tarefas ($\le 2$ arquivos), oferece o **Fast-Track** sob confirmação do usuário.
2. **Debate Adversário em *Blackboard* (`plan-debater`)**: Submete o plano a um debate rigoroso em `discussao/<slug>/` entre Red Team (`plan-red-team`) e Blue Team (`plan-blue-team`), julgado por um Árbitro Neutro (`plan-referee`) que filtra abstrações e escalas irreais, gerando um artefato nativo de visualização no Antigravity com links clicáveis para os relatórios de `discussao/` e consolidando críticas aceitas vs. ignoradas com opções contextualizadas e aplicação interativa via `ask_question`.
3. **Execução de Planos (`plan-executor`)**: Consome o arquivo do plano com passagem híbrida de contexto (inline no prompt quando Seção 1 + Etapa $K$ $\le 50$ linhas, ou por referência se maior), orquestra o `code-implementer` (zero builds/linters), aplica o **Express Track** em alterações Nível 1 ($\le 30$ linhas locais aprovadas diretamente pelo orquestrador sem spawnar `code-reviewer`) ou aciona o `code-reviewer` nos Níveis 2 e 3, atualiza o checklist (`- [x]`), executa o **Git Step Committer** em comando único (`git add + git commit` com `WaitMsBeforeAsync: 10000`), oferece **Rollback Cirúrgico** / **Re-anchoring Assistido** em caso de bloqueio e fecha o ciclo com o **End-of-Plan Gatekeeper** (validação de build global + resumo de PR inline).
4. **Ideação Paralela em *Blackboard* Isolado (`idea-orchestrator`)**: Pipeline híbrido (suporte *Brownfield* e *Greenfield*) em `ideation/`: exploração e mapeamento de oportunidades latentes com evidência `arquivo:linha` (`project-explorer` em `01-diagnostico.md`), ideação concorrente com 3 instâncias especializadas de `feature-ideator` (`02a-propostas-produto.md`, `02b-propostas-arquitetura.md`, `02c-propostas-dx.md`) e curadoria crítica com Scorecard, Roadmap em Mermaid (`feature-evaluator` em `03-curadoria-roadmap.md`) e Artefato Nativo de visualização na UI.
5. **Auditoria e Limpeza de Code Slop (`find-code-slop`)**: Delega a varredura *search-first* e *tool-assisted* (com `grep_search`, linters estáticos nativos, *safe-list* anti-falso-positivo, modo delta e persistência em *Blackboard* para repositórios inteiros) de falhas silenciosas, *escape hatches* de tipagem, *test slop*, dead code e abstrações prematuras ao `code-slop-auditor`, orquestrando a limpeza aprovada via `ask_question` com o `code-implementer`.
6. **Geração Divergente em Trio (`divergent-trio`)**: Dispara concorrentemente 3 subagentes com prismas técnicos ortogonais (Minimalista/KISS, Robusta/Modular e Inovadora/Alternativa), persistindo cada solução diretamente em seu respectivo arquivo de artefato no diretório especificado pelo usuário e sintetizando uma matriz comparativa de trade-offs exclusivamente no chat (sem gerar arquivos extras de consolidação em disco).
7. **Sincronização e Auditoria de Documentação (`update-docs`)**: Pipeline cirúrgico em 3 fases utilizando o diretório temporário `doc_review/` na raiz do projeto como *Blackboard*: exploração analítica e mapeamento de contratos reais com precedência de `AGENTS.md`/`design.md` (`project-explorer`), redação técnica focada e anti-slop (`doc-writer`) e auditoria estrita de conformidade e factualidade (`doc-reviewer`) com feedback loop e veredito formal.

---

## Ciclo de Vida: Design, Debate e Execução

```mermaid
flowchart TD
    subgraph Fase 1: Design do Plano
    A[Demanda / Requisito] --> B["Skill: plan-designer (Pre-Flight Search)"]
    B --> C["Arquivo: plans/slug.md (Verificação por Etapa)"]
    end

    C --> D{"Debater Plano?"}
    
    subgraph Fase 2: Debate Adversário em Blackboard
    D -->|Sim| E["Skill: plan-debater"]
    E --> F["plan-red-team (discussao/slug/01-red-team.md)"]
    F --> G["plan-blue-team (discussao/slug/02-blue-team.md)"]
    G --> H["plan-referee (discussao/slug/03-arbitragem.md)"]
    H --> I["Revisão & Aplicação Interativa"]
    I --> C
    end

    D -->|Pronto para Execução| J["Skill: plan-executor"]

    subgraph Fase 3: Execução Sequencial Isolada por Etapa
    J --> K["Etapa Pendente: [ ] Etapa K (Inline <= 50 linhas ou Ref)"]
    K --> L["Subagente: code-implementer (Edita por #Linicio-Lfim, Zero Build/Lint)"]
    L --> T{"Diff <= 30 linhas locais? (Nível 1)"}
    T -- "Sim (Express Track)" --> P["Kill subagentes + Marca [x] + Git Add & Commit Unificado"]
    T -- "Não (Nível 2 / 3)" --> M["Subagente: code-reviewer (Validação Nível 2 Focal / Nível 3 Global)"]
    M --> N{"Aprovado?"}
    N -- "Não (NECESSITA AJUSTES)" --> O["send_message na mesma dupla (Avalia apenas Delta)"]
    O --> L
    N -- "Sim (APROVADO)" --> P
    P --> Q{"Mais etapas?"}
    Q -- "Sim" --> K
    Q -- "Não" --> R["Finalizado: Status [x] Concluído + Build Global"]
    end
```

---

## Estrutura do Pacote

- `plugin.json`: Manifesto do plugin (v1.16.0).
- `rules/AGENTS.md`: Regras enxutas ativas enquanto o plugin estiver habilitado.
- **Skills (`skills/`)**:
  - `plan-designer/SKILL.md`: Concepção e criação de planos com validação de contratos e verificação por etapa.
  - `plan-debater/SKILL.md`: Orquestração de debate Red Team vs. Blue Team com arbitragem em `discussao/` e limpeza de subagentes.
  - `plan-executor/SKILL.md`: Execução sequencial por referência, isolamento por etapa, loop via `send_message` e limpeza automática de subagentes.
  - `idea-orchestrator/SKILL.md`: Orquestração de ideação paralela em 3 eixos com Blackboard isolado em `ideation/`, suporte *Brownfield*/*Greenfield* e artefato visual na UI.
  - `find-code-slop/SKILL.md`: Auditoria isolada *search-first* & *tool-assisted* de code slop (modo delta ou *Blackboard*) com limpeza delegada ao `code-implementer`.
  - `divergent-trio/SKILL.md`: Orquestração concorrente de 3 subagentes divergentes com gravação direta de artefatos em pasta designada e consolidação no chat.
  - `update-docs/SKILL.md`: Sincronização e auditoria de documentação técnica via `doc_review/` com `project-explorer`, `doc-writer` e `doc-reviewer`.
- **Subagentes (`agents/` — todos com `inheritCustomizations: false`, `inheritMcp: false` e ferramentas explícitas)**:
  - `plan-red-team.md`: Crítica adversária focada em riscos reais no código atual (anti-abstração) e invariante de build.
  - `plan-blue-team.md`: Defesa pragmática do plano (KISS/YAGNI, escala real e mitigações minimalistas).
  - `plan-referee.md`: Julgamento técnico neutro com filtragem de escala, inspeção de código e consolidação em duas seções.
  - `code-implementer.md`: Implementação cirúrgica com ferramentas nativas de escrita (zero build/lint automático nas etapas).
  - `code-reviewer.md`: Revisão somente leitura com diff isolado aos arquivos da etapa (`git --no-pager diff -- <arquivos>`) e Matriz de Decisão Adaptativa em 3 níveis (Nível 1: $\le 30$ linhas sem comando; Nível 2: $31\text{–}150$ linhas com check focal por arquivo; Nível 3: $> 150$ linhas ou mudança de contrato com check global).
  - `project-explorer.md`: Diagnóstico arquitetural em 2 camadas para ideação ou 3 camadas para documentação em *Blackboard*.
  - `feature-ideator.md`: Brainstorming técnico em 3 eixos ortogonais e gravação da Seção 2 no *Blackboard*.
  - `feature-evaluator.md`: Filtragem crítica, matriz de priorização e gravação das Seções 3–5.
  - `code-slop-auditor.md`: Varredura *search-first* & *tool-assisted* de dead code, *test slop*, *escape hatches* de tipagem e antipatterns com *safe-list* anti-falso-positivo.
  - `divergent-generator.md`: Geração técnica especializada de soluções sob prismas arquiteturais designados com persistência direta de artefato em disco.
  - `doc-writer.md`: Redação técnica cirúrgica de documentação em Markdown com precisão factual e zero AI slop.
  - `doc-reviewer.md`: Auditoria estrita em 3 eixos (regras locais/precedência, factualidade com código e qualidade de DX) com veredito acionável.
