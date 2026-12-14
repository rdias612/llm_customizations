# Squad Plugin (v1.24.2)

Plugin para Antigravity que fornece uma suíte enxuta e otimizada em consumo de contexto e velocidade para o ciclo de desenvolvimento com subagentes:

1. **Refinamento de Ideias, Exploração de Opções e Especificação (`sparring`)**: Parceiro de entrevista para amadurecer ideias ainda pouco refinadas (telas novas, fluxos ou mudanças complexas). Inspeciona o contexto do projeto silenciosamente, caça buracos e casos de borda no pedido via `ask_question`, destrava dúvidas de abordagem em 2 níveis (comparação rápida no chat ou disparo concorrente de 3 subagentes `divergent-generator` em `spec/opcoes_<slug>/` sob restrições *Direta/In-Place*, *Módulo Profundo* e *Declarativa* com limpeza automática das opções descartadas) e consolida o resultado em `spec/<funcionalidade_resumida>.md` com handoff acoplado no mesmo turno para o `plan-designer` (e criação opcional de issue via `gh issue create`).
2. **Design de Planos e Triagem Adaptativa (`plan-designer`)**: Consome `spec/<funcionalidade_resumida>.md` (ou o pedido direto), analisa contratos reais no código registrando o intervalo exato de linhas (`arquivo#Linicio-Lfim`), aplica o **Gate de Ambiguidade** quando necessário, decompõe a solução em **3 a 6 etapas coesas** com verificação adaptativa (`plans/<slug>.md`) e abre menu interativo (`ask_question` acoplado no mesmo turno do `write_file`) recomendando dinamicamente `plan-debater` (para planos complexos) ou `plan-executor` (para planos contidos).
3. **Debate Adversário em *Blackboard* (`plan-debater`)**: Submete o plano a um debate rigoroso em `discussao/<slug>/` entre Red Team (`plan-red-team`) e Blue Team (`plan-blue-team`), julgado por um Árbitro Neutro (`plan-referee`) que filtra abstrações e escalas irreais, gerando um artefato nativo de visualização no Antigravity no mesmo turno da decisão via `ask_question`, aplicando as críticas aprovadas com limpeza automática imediata de `discussao/<slug>/` e handoff acoplado para o `plan-executor`.
4. **Execução de Planos (`plan-executor`)**: Consome o arquivo do plano com passagem híbrida de contexto (inline no prompt quando Seção 1 + Etapa $K$ $\le 50$ linhas, ou por referência se maior), orquestra o `code-implementer` (zero builds/linters e âncora por nome de símbolo), aplica o **Express Track** com **Floor Guard** em alterações Nível 1 ($\le 30$ linhas locais aprovadas diretamente pelo orquestrador sem spawnar `code-reviewer`) ou aciona o `code-reviewer` nos Níveis 2 e 3, atualiza o checklist (`- [x]`), executa o **Git Step Committer** em comando único (`git add + git commit` com `WaitMsBeforeAsync: 10000`), oferece **Rollback Cirúrgico** / **Re-anchoring Assistido** em caso de bloqueio e fecha o ciclo com o **End-of-Plan Gatekeeper** (validação de build global + resumo de PR inline).
5. **Ideação Paralela em *Blackboard* Isolado (`idea-orchestrator`)**: Pipeline híbrido (suporte *Brownfield* e *Greenfield*) em `ideation/`: exploração e mapeamento de oportunidades latentes com evidência `arquivo:linha` (`project-explorer` em `01-diagnostico.md`), ideação concorrente com 3 instâncias especializadas de `feature-ideator` (`02a-propostas-produto.md`, `02b-propostas-arquitetura.md`, `02c-propostas-dx.md`) e curadoria crítica com Scorecard, Roadmap em Mermaid (`feature-evaluator` em `03-curadoria-roadmap.md`), Artefato Nativo de visualização na UI e handoff interativo (`ask_question`) para `sparring` ou `plan-designer`.
6. **Auditoria e Limpeza de Code Slop (`find-code-slop`)**: Delega a varredura *search-first* e *tool-assisted* (com linters estáticos nativos, *safe-list* anti-falso-positivo, Teste de Remoção em wrappers, classificação `Confirmado` / `A investigar` / `Descartado`, modo delta e persistência em *Blackboard* para repositórios inteiros) de falhas silenciosas, *escape hatches* de tipagem, *test slop*, dead code, abstrações prematuras e comentários óbvios/redundantes ao `code-slop-auditor`, orquestrando a limpeza dos itens confirmados via `ask_question` com o `code-implementer`.
7. **Auditoria Estrutural de Duplicação e Design (`audit-system-design`)**: Diagnóstico estritamente *read-only* via `system-design-auditor` para localizar duplicação de código/conhecimento, coordenação repetida ou fragmentada, contratos frágeis, reinvenção de módulos existentes, baixa coesão e complexidade sem uso demonstrável — usando análise de fluxo completo, histórico Git (*co-change*), Teste de Remoção e classificação `Confirmado` / `A investigar` / `Descartado`, com handoff interativo (`ask_question`) para `plan-designer` ou `sparring`.
8. **Sincronização e Auditoria de Documentação (`update-docs`)**: Pipeline cirúrgico em 3 fases utilizando o diretório temporário `doc_review/` na raiz do projeto como *Blackboard*: exploração analítica e mapeamento de contratos reais com precedência de `AGENTS.md`/`design.md` (`project-explorer`), redação técnica focada e anti-slop (`doc-writer`) e auditoria estrita de conformidade e factualidade (`doc-reviewer`) com feedback loop, veredito formal e limpeza interativa de `doc_review/` via `ask_question`.
9. **Prototipagem Conceitual e Visual em Trio (`concept-trio`)**: Roteia a demanda para 3 instâncias concorrentes de subagentes especializados — mockups de frontend HTML autocontidos (`ui-prototyper` em `mockups/`), decks/slides interativos (`slide-designer` em `decks/`), propostas de formato de documentação (`doc-prototyper` em `docs/propostas/`) ou protótipos conceituais livres (`concept-generator` em `concepts/`) — consolidando links, matriz comparativa e decisão (`ask_question`) no chat, sem alterar código de produção.
10. **Comparação de Abordagens Técnicas Divergentes (`divergent-trio`)**: Dispara 3 instâncias de `divergent-generator` em paralelo para materializar 3 soluções/arquiteturas alternativas no diretório solicitado, consolidando uma tabela comparativa de trade-offs no chat com handoff interativo (`ask_question`) para `plan-designer` ou `sparring`.
11. **Inicialização de Projeto ou Módulo (`project-scaffold`)**: Conduz sondagem de stack, gera estrutura inicial baseada em templates arquiteturais (`templates/clean-arch.md`, `templates/modular-monolith.md` ou Minimal) com tooling essencial e faz handoff interativo (`ask_question`) para `plan-designer` ou `sparring`.
12. **Refatoração Guiada (`guided-refactor`)**: Mapeia superfície pública e consumidores, valida baseline de testes verde, gera plano estruturado com apoio de `resources/refactor.md` e faz handoff interativo acoplado (`ask_question`) para `plan-debater` ou `plan-executor`.

---

## Ciclo de Vida: Sparring, Design, Debate e Execução

```mermaid
flowchart TD
    subgraph Fase 0: Refinamento Opcional
    S0[Ideia / Pedido Complexo] --> S1["Skill: sparring (Entrevista + Opções Nível 1/2)"]
    S1 --> S2["Arquivo: spec/funcionalidade.md (Desejo + Critérios de Aceite)"]
    end

    subgraph Fase 1: Design do Plano
    A[Demanda Direta] --> B["Skill: plan-designer (Pre-Flight + Gate de Ambiguidade)"]
    S2 --> B
    B --> C["Arquivo: plans/slug.md (Verificação por Etapa)"]
    end

    C --> D{"Debater Plano?"}
    
    subgraph Fase 2: Debate Adversário em Blackboard
    D -->|Sim| E["Skill: plan-debater"]
    E --> F["plan-red-team (discussao/slug/01-red-team.md)"]
    F --> G["plan-blue-team (discussao/slug/02-blue-team.md)"]
    G --> H["plan-referee (discussao/slug/03-arbitragem.md)"]
    H --> I["Revisão & Aplicação Interativa + Limpeza de discussao/"]
    I --> C
    end

    D -->|Pronto para Execução| J["Skill: plan-executor"]

    subgraph Fase 3: Execução Sequencial Isolada por Etapa
    J --> K["Etapa Pendente: [ ] Etapa K (Inline <= 50 linhas ou Ref)"]
    K --> L["Subagente: code-implementer (Edita por #Linicio-Lfim ou Símbolo, Zero Build/Lint)"]
    L --> T{"Diff <= 30 linhas locais + Floor Guard? (Nível 1)"}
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

- `plugin.json`: Manifesto do plugin (v1.24.2).
- `rules/AGENTS.md`: Regras enxutas e invariantes globais ativas enquanto o plugin estiver habilitado.
- **Skills (`skills/`)**:
  - `sparring/SKILL.md`: Entrevista guiada para encontrar buracos em ideias complexas, destravar dúvidas técnicas com 3 opções (no chat ou via 3x `divergent-generator`) e gerar `spec/<funcionalidade_resumida>.md`.
  - `divergent-trio/SKILL.md`: Disparo paralelo de 3 `divergent-generator` para materializar abordagens técnicas concorrentes no diretório solicitado com comparativo de trade-offs no chat.
  - `concept-trio/SKILL.md`: Prototipagem visual e conceitual em 3 eixos divergentes (`ui-prototyper`, `slide-designer`, `doc-prototyper` ou `concept-generator`) gravando direto em disco e consolidando no chat.
  - `project-scaffold/SKILL.md`: Sondagem de stack e geração de estrutura inicial de projeto/módulo com `templates/` (`clean-arch.md`, `modular-monolith.md`) e handoff para `plan-designer`.
  - `guided-refactor/SKILL.md`: Mapeamento de superfície pública e consumidores, validação de baseline de testes e planejamento de refatoração guiada com `resources/refactor.md` antes do `plan-executor`.
  - `plan-designer/SKILL.md`: Concepção e criação de planos com validação de contratos, verificação por etapa e guias em `resources/` (`bugfix.md`, `feature.md`).
  - `plan-debater/SKILL.md`: Orquestração de debate Red Team vs. Blue Team com arbitragem em `discussao/` e limpeza automática de arquivos intermediários e subagentes.
  - `plan-executor/SKILL.md`: Execução sequencial por referência, isolamento por etapa, loop via `send_message` e limpeza automática de subagentes.
  - `idea-orchestrator/SKILL.md`: Orquestração de ideação paralela em 3 eixos com Blackboard isolado em `ideation/`, suporte *Brownfield*/*Greenfield* e artefato visual na UI.
  - `find-code-slop/SKILL.md`: Auditoria isolada *search-first* & *tool-assisted* de code slop tático (modo delta ou *Blackboard*, incluindo remoção/melhoria de comentários redundantes) com limpeza dos itens confirmados delegada ao `code-implementer`.
  - `audit-system-design/SKILL.md`: Diagnóstico *read-only* de duplicação de código/conhecimento, coordenação repetida, contratos frágeis, reinvenção de módulos e coesão via `system-design-auditor`, com handoff para `plan-designer` ou `sparring`.
  - `update-docs/SKILL.md`: Sincronização e auditoria de documentação técnica via `doc_review/` com `project-explorer`, `doc-writer` e `doc-reviewer`.
- **Subagentes (`agents/` — todos com `inheritCustomizations: false`, `inheritMcp: false` e ferramentas explícitas)**:
  - `plan-red-team.md`: Crítica adversária focada em riscos reais no código atual (anti-abstração), rastreabilidade com `spec/` e invariante de build.
  - `plan-blue-team.md`: Defesa pragmática do plano (KISS/YAGNI, escala real e mitigações minimalistas).
  - `plan-referee.md`: Julgamento técnico neutro com filtragem de escala, classificação de reversibilidade e consolidação em duas seções.
  - `code-implementer.md`: Implementação cirúrgica com ferramentas nativas de escrita (zero build/lint automático nas etapas).
  - `code-reviewer.md`: Revisão somente leitura com diff isolado aos arquivos da etapa (`git --no-pager diff -- <arquivos>`), Floor Guard e Matriz de Decisão Adaptativa em 3 níveis.
  - `project-explorer.md`: Diagnóstico arquitetural em 2 camadas para ideação ou 3 camadas para documentação em *Blackboard*.
  - `feature-ideator.md`: Brainstorming técnico em 3 eixos ortogonais e gravação da Seção 2 no *Blackboard*.
  - `feature-evaluator.md`: Filtragem crítica, matriz de priorização e gravação das Seções 3–5.
  - `code-slop-auditor.md`: Varredura *search-first* & *tool-assisted* de dead code, *test slop*, *escape hatches* de tipagem, comentários óbvios/redundantes e antipatterns com Teste de Remoção, classificação de confiança e limites anti-falso-positivo.
  - `system-design-auditor.md`: Auditoria *read-only* de duplicação de conhecimento, coordenação fragmentada, contratos frágeis, reinvenção de recursos e coesão, com análise de fluxo completo, *co-change* no Git, Teste de Remoção e classificação `Confirmado` / `A investigar` / `Descartado`.
  - `divergent-generator.md`: Subagente acionado pelo `sparring` (Nível 2) para materializar soluções técnicas de implementação/código sob restrições competitivas (*Direta/In-Place*, *Módulo Profundo* e *Declarativa*).
  - `ui-prototyper.md`: Subagente de prototipagem visual para mockups de telas e interfaces HTML autocontidas (Tailwind CDN + JS vanilla).
  - `slide-designer.md`: Subagente de arquitetura de apresentações e decks interativos em HTML ou roteiros em Markdown.
  - `doc-prototyper.md`: Subagente de propostas conceituais de documentação (tutorial, referência, cookbook — distinto do `doc-writer` de produção).
  - `concept-generator.md`: Subagente generalista para protótipos conceituais livres (jornadas, fluxos, templates, PRDs — distinto do `divergent-generator` de implementação).
  - `doc-writer.md`: Redação técnica cirúrgica de documentação em Markdown com precisão factual e zero AI slop.
  - `doc-reviewer.md`: Auditoria estrita em 3 eixos (regras locais/precedência, factualidade com código e qualidade de DX) com veredito acionável.
