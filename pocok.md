# Sugestões de Melhoria para `antigravity/squad` (Inspirado em `mattpocock-skills`)

Análise comparativa entre o plugin [`antigravity/squad`](antigravity/squad/README.md) (`v1.16.0`) e os padrões do repositório `mattpocock-skills`, priorizada por retorno prático e aderência a KISS/YAGNI.

---

## Resumo de Prioridades

| Prioridade | Melhoria | Alvo Principal | Esforço |
| :--- | :--- | :--- | :--- |
| **P0 (Bugs/Consistência)** | Corrigir tools faltantes/divergentes, links relativos e artefato residual | `agents/*.md`, `skills/update-docs/`, `ideation_report.md` | Baixo |
| **P1 (Alto Impacto)** | Podar `rules/AGENTS.md` (reduzir *context load* permanente) | `antigravity/squad/rules/AGENTS.md` | Baixo |
| **P1 (Alto Impacto)** | Separar `code-reviewer` em 2 eixos (`Spec` vs `Standards` + *smell baseline*) | `antigravity/squad/agents/code-reviewer.md` | Baixo |
| **P1 (Alto Impacto)** | Checkpoint pré-plano (*grilling*) + `GLOSSARY.md` / ADRs no `plan-designer` | `antigravity/squad/skills/plan-designer/SKILL.md` | Médio |
| **P2 (Evolução)** | Padrão **Expand–Contract** e âncoras por símbolo no `plan-designer` / `code-implementer` | `plan-designer/SKILL.md`, `code-implementer.md` | Baixo |
| **P2 (Evolução)** | Enriquecer resumo de PR (`Before/After` + *Merge Danger*) no `plan-executor` | `antigravity/squad/skills/plan-executor/SKILL.md` | Baixo |
| **P2 (Evolução)** | *Deletion test* (*deep modules*) e detecção de testes tautológicos | `code-slop-auditor.md`, `feature-ideator.md` | Baixo |
| **P3 (Novas Skills)** | Adicionar `debug-loop` (`diagnosing-bugs`) e `retro` (evolução do ambiente) | `antigravity/squad/skills/` | Médio |

---

## P0 — Correções Técnicas Imediatas no `antigravity/squad`

Problemas concretos identificados nos arquivos atuais que afetam confiabilidade e portabilidade entre PCs:

1. **`doc-reviewer.md` sem ferramenta de escrita declarada**
   - Em [`antigravity/squad/agents/doc-reviewer.md`](antigravity/squad/agents/doc-reviewer.md#L4-L10), `tools` lista apenas `send_message`, `find_by_name`, `grep_search`, `view_file`, `list_dir` e `run_command`.
   - Porém, a linha 29 do mesmo arquivo e [`antigravity/squad/skills/update-docs/SKILL.md`](antigravity/squad/skills/update-docs/SKILL.md#L113) exigem que ele grave o parecer em `doc_review/review_report.md`.
   - **Ação**: Adicionar a ferramenta de escrita nativa no frontmatter de `doc-reviewer.md` (ou restringir ao retorno no chat para que o orquestrador grave o arquivo).

2. **Divergência de nomes de ferramentas entre subagentes (`inheritCustomizations: false`)**
   - `plan-red-team.md`, `plan-blue-team.md` e `plan-referee.md` declaram `read_file` e `write_file`.
   - `code-implementer.md`, `code-reviewer.md`, `code-slop-auditor.md`, `project-explorer.md`, `feature-ideator.md`, `feature-evaluator.md`, `doc-writer.md` e `divergent-generator.md` declaram `view_file`, `write_to_file`, `replace_file_content` e `multi_replace_file_content`.
   - Algumas skills (`plan-debater/SKILL.md`, `idea-orchestrator/SKILL.md`) citam `write_file` e `edit_file`.
   - **Ação**: Validar no harness do Antigravity quais nomes exatos o runtime expõe para subagentes isolados e padronizar todos os `agents/*.md` e `skills/*/SKILL.md`.

3. **Links `file:///` inválidos em `update-docs`**
   - Em [`antigravity/squad/skills/update-docs/SKILL.md`](antigravity/squad/skills/update-docs/SKILL.md#L131-L133), os links usam `file:///doc_review/doc_spec.md` (sem `<workspace_path>`), diferentemente de `plan-debater` e `idea-orchestrator` que usam `file:///<workspace_path>/...`.
   - **Ação**: Padronizar para `file:///<workspace_path>/doc_review/...`.

4. **Artefato histórico com caminho absoluto de usuário dentro do pacote**
   - [`antigravity/squad/ideation_report.md`](antigravity/squad/ideation_report.md#L12) é um relatório antigo (`v1.7.0`, `2026-10-20`) contendo caminhos locais absolutos de usuário, violando a regra de portabilidade do repositório caso a pasta `antigravity/squad/` seja copiada entre máquinas.
   - **Ação**: Remover o arquivo do diretório distribuível do plugin (ou sanitizar os caminhos caso queira mantê-lo apenas como referência histórica fora do pacote).

---

## P1 — Melhorias de Alto Retorno no Fluxo Atual

### 1. Enxugar `rules/AGENTS.md` (Carga de Contexto vs. Carga Cognitiva)
* **Inspiração (`mattpocock-skills`)**: `writing-for-agents` (`SKILL.md` e `SKILL-MECHANICS.md`) e `retro`.
* **Diagnóstico**: Hoje [`antigravity/squad/rules/AGENTS.md`](antigravity/squad/rules/AGENTS.md) é carregado em **toda mensagem** quando o plugin está ativo e repete detalhes procedurais já documentados nas skills (nomes exatos de arquivos de `ideation/` e `doc_review/`, `WaitMsBeforeAsync`, limites de Express Track, flags de commit). Além disso, concentra muitas negações (`NUNCA`, `PROIBIDO`, `NÃO`), que trazem o comportamento indesejado para o contexto.
* **O que implementar**:
  * Reduzir `rules/AGENTS.md` a **ponteiros curtos de ativação + invariantes globais** (ex.: precedência de `AGENTS.md`/`GEMINI.md` local, delegação com `kill` ao fim de cada fase e gatilho de cada skill).
  * Manter detalhes operacionais em **fonte única da verdade** dentro de cada `SKILL.md`.
  * Trocar regras negativas por instruções positivas diretas sempre que possível.
  * Avaliar `disable-model-invocation: true` (se suportado pelo harness) para fluxos estritamente sob demanda (ex.: `plan-executor`, `plan-debater`), reduzindo disparos acidentais e carga de descrições.

### 2. Dividir `code-reviewer` em 2 Eixos: **Spec** vs. **Standards** (+ *Smell Baseline*)
* **Inspiração (`mattpocock-skills`)**: `code-review/SKILL.md`.
* **Diagnóstico**: [`antigravity/squad/agents/code-reviewer.md`](antigravity/squad/agents/code-reviewer.md) avalia critérios da etapa, regras locais, bugs e qualidade numa lista única. Um código limpo que implementou o comportamento errado — ou um código funcional que violou convenções — pode mascarar o outro eixo.
* **O que implementar**:
  * Estruturar o parecer de `code-reviewer.md` em duas seções separadas, nunca misturadas:
    1. **Eixo 1 — Spec / Critérios da Etapa**: requisitos faltantes, *scope creep* (código não pedido na etapa) e desvios de comportamento.
    2. **Eixo 2 — Standards & Smells**: aderência a `AGENTS.md` + uma *smell baseline* enxuta (ex.: *Speculative Generality*, *Duplicated Code*, *Shotgun Surgery*, *Mysterious Name*, *Primitive Obsession*), marcando smells como **julgamento técnico** (não violação dura) e pulando explicitamente o que linters/typecheckers já verificam.
  * Em etapas **Nível 3** (`> 150` linhas ou mudança de contrato compartilhado), permitir que `plan-executor` dispare dois subagentes de revisão em paralelo (um focado em **Spec + consumidores** e outro em **Standards**) para evitar contaminação de contexto.

### 3. Alinhamento Pré-Plano (*Grilling*) e Memória de Domínio no `plan-designer`
* **Inspiração (`mattpocock-skills`)**: `grilling/SKILL.md`, `grill-with-docs/SKILL.md` e `domain-modeling/SKILL.md`.
* **Diagnóstico**: [`antigravity/squad/skills/plan-designer/SKILL.md`](antigravity/squad/skills/plan-designer/SKILL.md) vai direto do pedido para o Pre-Flight no código e gera `plans/<slug>.md`, assumindo decisões ambíguas de produto/contrato que só vêm à tona depois (no `plan-debater` ou na execução).
* **O que implementar**:
  * Adicionar um **Passo 1.5 opcional (Gate de Ambiguidade)** no `plan-designer`:
    * Tudo que for **fato verificável no repositório** (assinaturas, rotas, dependências) o agente investiga sozinho no Pre-Flight — nunca pergunta ao usuário.
    * Tudo que for **decisão de escopo/comportamento em aberto** na fronteira do pedido vai em 1–2 rodadas enxutas via `ask_question`, sempre trazendo uma opção `(Recommended)` para aprovação rápida.
  * Instruir `plan-designer`, `plan-red-team` e `project-explorer` a ler `GLOSSARY.md` e `docs/adr/` (caso existam no repo-alvo) para manter vocabulário consistente e não re-litigar decisões arquiteturais já registradas.

---

## P2 — Evoluções de Engenharia e Qualidade

### 4. Padrão **Expand–Contract** e Âncoras Resilientes a Mudanças de Linha
* **Inspiração (`mattpocock-skills`)**: `to-tickets/SKILL.md` e `triage/AGENT-BRIEF.md`.
* **O que implementar**:
  * Documentar no `plan-designer/SKILL.md` o padrão **Expand–Contract** para refatorações amplas (*wide refactors*, como renomear coluna, tipo ou assinatura muito usada):
    1. **Expand**: adicionar a nova forma preservando a antiga (build verde).
    2. **Migrate**: migrar chamadores em etapas verdes.
    3. **Contract**: remover a forma antiga quando não restarem consumidores.
  * Em [`antigravity/squad/agents/code-implementer.md`](antigravity/squad/agents/code-implementer.md), explicitar que `arquivo#Linicio-Lfim` no plano é o ponto de partida, mas se etapas anteriores tiverem alterado o mesmo arquivo, o implementador deve localizar o alvo pelo **nome do símbolo** via `grep_search` antes de editar.

### 5. Resumo de PR com Evidência Real e *Merge Danger* no `plan-executor`
* **Inspiração (`mattpocock-skills`)**: `pr/SKILL.md`.
* **O que implementar**: No Passo 3 de [`antigravity/squad/skills/plan-executor/SKILL.md`](antigravity/squad/skills/plan-executor/SKILL.md#L97-L101), estruturar o bloco de PR inline em 3 partes curtas:
  1. **Resumo Visual**: menor representação útil (árvore de arquivos/chamadas, diagrama curto ou diff conceitual).
  2. **Evidência Before/After**: comando de build/teste realmente executado e o resultado observado.
  3. **Merge Danger**: classificar o risco de reversão (`Two-way door` vs. `One-way door` para schemas/migrações/contratos públicos) + *Blast Radius*.

### 6. *Deep Modules* (*Deletion Test*) e Detecção de Testes Tautológicos
* **Inspiração (`mattpocock-skills`)**: `codebase-design/SKILL.md`, `improve-codebase-architecture/SKILL.md` e `tdd/SKILL.md`.
* **O que implementar**:
  * Em [`antigravity/squad/agents/code-slop-auditor.md`](antigravity/squad/agents/code-slop-auditor.md), reforçar a categoria de **Test Slop** para pegar:
    * **Testes tautológicos**: asserções que recalculam o valor esperado repetindo a fórmula da implementação em vez de usar um literal/oráculo independente.
    * **Testes acoplados a implementação**: mocks de colaboradores internos em vez de testar através do *seam* (interface pública).
  * No eixo de Arquitetura de [`antigravity/squad/agents/feature-ideator.md`](antigravity/squad/agents/feature-ideator.md) (e como dica opcional no `code-slop-auditor`), incluir o **Deletion Test**: identificar módulos *rasos* (*shallow modules*) cuja interface é quase tão complexa quanto o corpo, onde consolidar atrás de uma interface menor melhora *locality* e testabilidade.

---

## P3 — Novas Skills Opcionais para Fechar Lacunas do Ciclo

Caso queira expandir o `squad` além de planejamento/execução/slop/docs, duas skills do `mattpocock-skills` preenchem lacunas reais sem duplicar o que já existe:

1. **`debug-loop`** *(inspirada em `diagnosing-bugs/SKILL.md`)*
   - **Problema que resolve**: o `squad` planeja e executa features bem, mas não possui um fluxo disciplinado para bugs intermitentes, regressões ou problemas difíceis.
   - **Fluxo enxuto**:
     1. Exigir um **loop de feedback rápido e determinístico** (teste, script HTTP/CLI ou `git bisect`) que já reproduza o sintoma exato (*red*) antes de formular teorias.
     2. Minimizar o caso de reprodução até sobrar apenas o que é essencial.
     3. Gerar 3–5 hipóteses falsificáveis (se X for a causa, mudar Y faz Z) e instrumentar com logs prefixados (`[DEBUG-<id>]`).
     4. Corrigir com teste de regressão no *seam* adequado e remover toda instrumentação temporária.

2. **`retro`** *(inspirada em `retro/SKILL.md`)*
   - **Problema que resolve**: como este repositório centraliza suas customizações entre PCs, falta um mecanismo sistemático para melhorar o próprio `squad` e o ambiente dos projetos após sessões difíceis.
   - **Fluxo enxuto**: revisar uma sessão (ou um plano que sofreu ≥ 2 ciclos de `NECESSITA AJUSTES` / *re-anchoring*) para propor melhorias **no ambiente** (nunca no app):
     * Erros mecânicos recorrentes → virar check determinístico (linter/typecheck/hook) no projeto em vez de regra de texto.
     * Regras ignoradas ou redundantes no `squad` → podar *no-ops* em `rules/AGENTS.md` e `skills/`.
     * Pontos de atrito na navegação → sugerir ponteiros curtos no `AGENTS.md` do projeto.

---

## O Que **Não** Vale Importar (Manter Diferencial do `squad`)

* **Não substituir o Blackboard por issue trackers externos (`to-tickets` / `wayfinder` / `setup-matt-pocock-skills`)**: o modelo do `squad` baseado em arquivos locais (`plans/`, `discussao/`, `ideation/`, `doc_review/`) é muito mais rápido, autocontido e portátil entre PCs sem exigir setup por repositório.
* **Não adotar worktrees obrigatórios por etapa (`implement-spec`)**: para execução sequencial com invariante de build, o modelo atual de dupla isolada (`code-implementer` + `code-reviewer`) + Express Track + rollback por whitelist tem bem menos atrito operacional (especialmente no Windows).
