# Spec: Auditoria Funcional Fim a Fim e Polish de UX (`bug-hunt`) no Plugin Squad

- **Data**: 2026-11-19
- **Status**: Refinada (Pronta para `plan-designer`)
- **Arquivo**: `spec/bug-hunt-and-ux-polish.md`

## 1. O Desejo (Objetivo e Porquê)
Adicionar ao plugin **`squad`** (`antigravity/squad/`) a terceira dimensão de auditoria — **`bug-hunt`** (com o subagente dedicado **`bug-hunter`**) — focada em encontrar onde o comportamento atual **já está quebrado em runtime ou na UX** ao atravessar camadas (falhas de costura/*seam bugs*, condições de corrida/estado obsoleto e defeitos de fluxo de UI/diálogos), complementando sem sobreposição as duas skills existentes que preservam comportamento (`find-code-slop` para higiene tática local e `audit-system-design` para consolidação arquitetural/DRY).

## 2. Comportamento Esperado e Decisões Fechadas
- **Decisões do Usuário (Fluxo Principal / Estrutura / Abordagem Escolhida)**:
  - **Topologia Unificada (`bug-hunt` + `bug-hunter`)**: Criar `antigravity/squad/skills/bug-hunt/SKILL.md` e `antigravity/squad/agents/bug-hunter.md` (~65–75 linhas, seguindo a densidade enxuta dos auditores irmãos) unificando a caça a bugs funcionais fim a fim com a lente de polish de UX/diálogos, aceitando também foco específico quando o usuário pedir apenas UX/diálogos ou apenas lógica/backend.
  - **Execução Enxuta com 1 Subagente + Recorte Guiado por Fluxo/Costura + Modo *Blackboard***: Orquestrar sempre **1 instância** de `bug-hunter` (sem fan-out múltiplo). Em vez de varrer repositórios inteiros de forma rasa, o auditor sempre rastreia **fluxos completos fim a fim** (abrindo os pares de costura chamador $\leftrightarrow$ chamado) e utiliza o Modo *Blackboard* em disco (`docs/bug_hunt_report.md` se `docs/` existir, ou `bug_hunt_report.md` na raiz) quando o recorte atravessar múltiplos módulos/fluxos.
  - **Fronteira Clara entre os 3 Auditores (Desempate por Intenção)**:
    - **`bug-hunt`**: comportamento quebrado em runtime, perda de dados/input do usuário, falhas de contrato entre camadas ou defeitos de fluxo de UX/diálogo (*exige mudança de comportamento para corrigir*).
    - **`find-code-slop`**: higiene tática local, código morto, tipagem frouxa, wrappers triviais e comentários redundantes (*limpeza sem alterar comportamento funcional*).
    - **`audit-system-design`**: conhecimento duplicado, coordenação fragmentada e acoplamento estrutural (*consolidação guiada pelo Teste de Remoção*).
  - **Retroalimentação Cirúrgica nos Auditores Existentes (Sem *Test Slop*)**:
    - O campo **`Test gap`** é **obrigatório apenas no `bug-hunter`** (para todo achado `Confirmado`).
    - Em `code-slop-auditor.md` e `system-design-auditor.md`, reforçar cirurgicamente (1 parágrafo) a **Refutação Adversária (*"Prove it or drop it"*)** contra guards a montante, chamadores reais e `AGENTS.md`/`GEMINI.md`, mencionando lacuna de teste apenas quando aplicável (falhas silenciosas / *test slop* no `code-slop-auditor`, ou divergência funcional em caminhos duplicados no `system-design-auditor`), sem forçar `Test gap` em código morto, comentários ou coesão estrutural.
  - **Alcance Restrito ao Harness Antigravity (`antigravity/squad`)**: Nesta entrega, as alterações ficam restritas ao plugin `antigravity/squad` (sem espelhamento em `codex/agent-orchestrator`).

- **Regras de Negócio e Casos de Borda (Erros, Estados Vazios, Limites)**:
  - **Três Modos de Escopo no Passo 1 do `bug-hunt`**:
    1. **Escopo por Funcionalidade / Fluxo ou Diretório**: mapeia todas as camadas tocadas pela feature (UI/componentes, store/estado, services/client, tipos/contratos, backend/handlers e testes) + inventário de paridade de todos os entry-points alcançáveis pelo usuário (toolbar, menu de contexto, atalho, command palette, modal, drag-and-drop).
    2. **Modo `recent` (Working Tree + Git Churn com Expansão de Costura)**: quando o usuário pedir para caçar bugs no que mudou recentemente ou sem alvo específico:
       - Combina alterações locais (`git status --porcelain` e `git --no-pager diff HEAD --name-only`, sem assumir `HEAD` se não houver commit inicial) com os arquivos de código de maior churn recente via `git --no-pager log --since="3 weeks ago" --diff-filter=ACMR --name-only --pretty=format:` (com fallback automático para `git --no-pager log -n 30 --diff-filter=ACMR --name-only --pretty=format:` caso a janela de 3 semanas esteja vazia), ignorando lockfiles, snapshots e artefatos gerados.
       - Usa os arquivos modificados como **sementes (*seeds*)** e abre obrigatoriamente seus **pares de costura** (ex.: se o handler backend mudou, abre o service/componente chamador no frontend e vice-versa).
    3. **Escopo Amplo / Múltiplos Fluxos (Modo *Blackboard* com Priorização)**: se o usuário apontar o repositório inteiro ou um domínio amplo, o `bug-hunter` seleciona os **3 a 5 fluxos críticos de maior risco/churn** para rastrear fim a fim com profundidade (declarando nos limites da análise quais fluxos foram cobertos e quais ficaram fora), grava o laudo completo em `<caminho_relatorio>` (`docs/bug_hunt_report.md` ou `bug_hunt_report.md`) e retorna no chat apenas o resumo executivo (máx. 15 linhas).
  - **Protocolo de Rastreamento e Taxonomia Agnóstica de 8 Categorias no `bug-hunter`**:
    - **Fase 0 — Mapa de Camadas e Paridade de Entry-Points**: inventário das camadas do fluxo e matriz de entry-points equivalentes para a mesma ação.
    - **Fase 1 — Trace Fim a Fim nas Costuras**: `Gesto/Input → Handler UI → Service/Client → Chamada IPC/HTTP/RPC → Backend/DB → Retorno/Erro → Mutação de Estado/Store → Re-render → Feedback visual`.
    - **Fase 2 — Varredura nas 8 Categorias Agnósticas de Stack**:
      1. *Costuras de Contrato (Contract Seams)*: divergência de serialização/casing (`snake_case` vs `camelCase`), payload real vs. tipo estático, `null` vs `undefined` e checks falsy (`if (x)`) que quebram com `0`, `false` ou `""`.
      2. *Fiação de Eventos e Assimetria entre Irmãos (Event Wiring & Sibling Asymmetry)*: eventos sem listener, ou handlers irmãos (`add`/`update`/`remove`) e entry-points paralelos onde um atualiza estado/emite evento/valida e o outro esquece.
      3. *Fluxo de Diálogos, Feedback, Estabilidade Visual e Responsividade Mobile (UI/UX Polish)*:
         - **Ciclo de vida de modais/diálogos e preservação de input**: erros que apenas logam no console sem feedback ao usuário; **diálogos/modais que fecham no erro e destroem o input digitado pelo usuário**; estado/erro antigo (*stale state*) ao reabrir modal ou trocar contexto; falta de focus trap / `Escape` / `Enter`.
         - **Estados assíncronos visuais**: falta de estado *loading/disabled* permitindo *double-submit*; **optimistic UI sem rollback visual quando a chamada falha**; **estado de loading preso (*spinner/skeleton* infinito por ausência de `finally`) ou erro mascarado como estado vazio**.
         - **Estabilidade de Layout na Interação e Mobile (*Cenários Concretos de Gatilho*)**:
           - *Deslocamento ao clicar (Interaction Layout Shift)*: ao clicar num botão ou alternar estado (ex.: label muda de `"Salvar"` para `"Salvando..."`, entra spinner/badge, borda de seleção aparece ou mensagem de erro/validação é injetada acima do botão), o componente muda de tamanho ou quebra linha no celular/desktop e **empurra ou desloca os outros elementos da tela** (ausência de `shrink-0`, `whitespace-nowrap`, largura/altura mínima reservada ou alerta empurrando o alvo de toque).
           - *Esmagamento/Empurrão em Viewports Estreitas (Mobile Flex/Grid Traps)*: textos dinâmicos sem `min-w-0` / `truncate` dentro de containers `flex`/`grid` que empurram botões de ação (sem `shrink-0`) para fora da tela ou desalinhados no celular.
           - *Modais/Rodapés Cortados no Mobile*: diálogos, drawers ou listas que expandem ao clicar sem `max-h` (`dvh`) + `overflow-y-auto` no corpo e `shrink-0` no rodapé, escondendo o botão de confirmação abaixo da viewport/teclado virtual.
           - *Vazamento de Clique/Toque (Event Bubbling)*: botão de ação rápida (ex.: excluir/favoritar/menu) dentro de um card ou linha clicável sem `stopPropagation()`, disparando navegação e ação ao mesmo tempo ao tocar no celular.
      4. *Coerência entre Provedores / Adaptadores Paralelos*: implementações equivalentes (integrações, gateways, providers) onde falta paginação, timeout, refresh, confirmação ou tratamento de erro em apenas uma delas.
      5. *Assincronismo, Condições de Corrida e Estado Obsoleto (Async, Races & Staleness)*: promises não tratadas, estado mutável compartilhado entre chamadas concorrentes (sem chaveamento ou `AbortController`), gravação de estado pós-`await` após o usuário já ter trocado de entidade/aba/projeto ativo, e listeners/timers sem teardown na desmontagem.
      6. *Segurança e Robustez de Backend/IO*: path traversal em entradas do usuário, exceções/unwraps não tratados em fronteiras de IO/rede, exposição de erros brutos internos e mutações sem a mesma checagem de autorização dos handlers irmãos.
      7. *Operações Destrutivas*: ausência de confirmação explícita informando escopo/quantidade real afetada, falha ao abortar no cancelamento ou ausência de rollback/recuperação esperada.
      8. *Becos sem Saída e Features Meio Conectadas (Dead Ends)*: controles visíveis ligados a no-ops/`TODO`, ou configurações persistidas que nunca são lidas/aplicadas em runtime.
  - **Fase 3 — Refutação Adversária (*"Prove it or drop it"*) e Verificação Diagnóstica**:
    - Para cada candidato, tentar ativamente refutá-lo buscando guards a montante, tratamento no chamador, garantias do tipo/framework ou decisões documentadas em `AGENTS.md` / `GEMINI.md`.
    - Usar `run_command` com `WaitMsBeforeAsync: 10000` em modo estritamente *read-only*/diagnóstico para inspecionar ou rodar testes unitários/typecheck existentes do módulo alvo quando útil para comprovar o comportamento ou confirmar se o `Test gap` é real.
    - Todo achado mantido precisa de um **Cenário de Reprodução Concreto**: *"Usuário faz X com estado Y → código em `arquivo:linha` executa Z → resultado obtido vs. esperado"*.
    - Sem cota artificial: se não houver bugs reais após a refutação, reportar **zero achados** (resultado válido).
  - **Fase 4 — Classificação e `Test gap`**:
    - Agrupar sintomas pela mesma causa-raiz e separar gravidade (`🔴 Crítico`, `🟡 Moderado`, `🟢 Polish/UX`) de confiança (`Confirmado`, `A investigar`, `Descartado`).
    - Todo item `Confirmado` exige: evidência com link clicável (`[arquivo:L10-L25](file:///...)`), cenário de reprodução concreto, correção mínima sugerida (*Minimal Fix*) e **`Test gap`** (qual teste existente falhou em pegar e por quê, ou qual teste de regressão específico deve ser adicionado).

- **Padrões Assumidos pelo Agente**:
  - **Isolamento do Subagente**: `bug-hunter.md` terá `inheritCustomizations: false`, `inheritMcp: false` e ferramentas `send_message`, `read_file`, `write_file`, `run_command` (estritamente *read-only* no código de produção; `write_file` permitido apenas em `<caminho_relatorio>` quando no Modo *Blackboard*).
  - **Handoff Pós-Auditoria Adaptativo no `bug-hunt`**: Após encerrar o `bug-hunter` com `manage_subagents(Action="kill")`, o orquestrador consultará o usuário via `ask_question` ajustando a opção `(Recommended)` ao porte das correções:
    - **Se os achados `Confirmado` forem contidos/cirúrgicos** ($\le 3$ arquivos de produção e sem mudança de contrato entre camadas):
      1. `(Recommended) Corrigir itens Confirmados (🔴 Crítico e 🟡 Moderado) + testes de regressão via code-implementer`
      2. `Corrigir todos os itens Confirmados (incluindo 🟢 Polish/UX) + testes via code-implementer`
      3. `Gerar plano estruturado em plans/bugfix-<slug>.md via plan-designer`
      4. `Manter apenas o relatório (não alterar código)`
    - **Se os achados `Confirmado` exigirem mudanças multi-camada, alteração de contrato ou $> 3$ arquivos**:
      1. `(Recommended) Gerar plano estruturado em plans/bugfix-<slug>.md via plan-designer`
      2. `Corrigir apenas itens Confirmados pontuais/isolados + testes via code-implementer`
      3. `Refinar comportamento esperado dos itens A investigar com sparring` *(incluir quando houver ambiguidade de regra de produto/UX)*
      4. `Manter apenas o relatório (não alterar código)`
  - **Bump de Versão do Plugin Squad**: Atualizar `antigravity/squad/plugin.json` de `1.23.1` para `1.24.0` (nova skill e novo subagente), sincronizando a versão e o catálogo em `antigravity/squad/README.md`, `antigravity/README.MD` e `antigravity/squad/rules/AGENTS.md`.
- **Pontos de Conexão no Projeto**:
  - `antigravity/squad/skills/bug-hunt/SKILL.md` (novo)
  - `antigravity/squad/agents/bug-hunter.md` (novo)
  - `antigravity/squad/agents/code-slop-auditor.md` e `antigravity/squad/agents/system-design-auditor.md` (reforço cirúrgico de Refutação Adversária sem *test slop*)
  - `antigravity/squad/skills/find-code-slop/SKILL.md` e `antigravity/squad/skills/audit-system-design/SKILL.md` (desempate claro de fronteira com `bug-hunt` na descrição/roteamento)
  - `antigravity/squad/rules/AGENTS.md`, `antigravity/squad/plugin.json`, `antigravity/squad/README.md` e `antigravity/README.MD`

## 3. Rascunho Visual / Fluxo
```text
[Usuário: "cace bugs / audite UX no fluxo X ou 'recent'"]
       │
       ▼
[Skill: bug-hunt] ──► Passo 1: Define Escopo (Fluxo/Feature, Modo 'recent' com expansão de pares de costura, ou Blackboard priorizando 3-5 fluxos críticos)
       │
       ▼
[Subagente: bug-hunter (1 instância Read-Only, ~70 linhas)]
  ├── Fase 0: Mapa de Camadas + Paridade de Entry-Points
  ├── Fase 1: Trace Fim a Fim nas Costuras (Gesto → UI → Service → Backend → Store → UI)
  ├── Fase 2: Varredura nas 8 Categorias (Seams, Eventos/Irmãos, Diálogos/UX/Optimistic/Loading, Provedores, Async/Stale, Backend, Destrutivas, Dead Ends)
  ├── Fase 3: Refutação Adversária ("Prove it or drop it" contra guards/chamadores/AGENTS.md + check diagnóstico via run_command)
  └── Fase 4: Laudo agrupado por causa-raiz (Confirmado / A investigar / Descartado) com Repro Concreto + Minimal Fix + Test Gap
       │
       ▼
[Orquestrador: kill bug-hunter + ask_question adaptativo por porte]
  ├── Fixes contidos (<= 3 arquivos): (Recommended) code-implementer (+ testes de regressão)
  ├── Fixes multi-camada (> 3 arquivos): (Recommended) plan-designer (plans/bugfix-<slug>.md)
  ├── Dúvida de regra/UX em 'A investigar': sparring
  └── Manter apenas o relatório
```

## 4. Fora de Escopo e Restrições (Anti-Goals)
- **Fora de Escopo (O que NÃO fazer nesta entrega)**:
  - Não espelhar a skill ou o agente em `codex/agent-orchestrator`, `copilot/` ou `zcode/`.
  - Não criar fan-out automático de múltiplos subagentes no `bug-hunt`.
  - Não incluir referências acopladas a stacks ou projetos específicos (como `src-tauri/`, componentes `gn-*` ou caminhos locais de usuário).
- **Anti-Goals (O que evitar para não degradar a experiência/sistema)**:
  - Não forçar `Test gap` em achados de código morto, comentários redundantes ou coesão estrutural nos auditores irmãos (`code-slop-auditor` e `system-design-auditor`).
  - Não permitir que o `bug-hunter` faça varredura rasa no repositório inteiro sem rastrear os pares de costura chamador $\leftrightarrow$ chamado ou invente achados hipotéticos sem cenário de reprodução passo a passo.
  - Não enviar itens `A investigar` para correção automática no `code-implementer`.

## 5. Critérios de Aceite
- [ ] `antigravity/squad/agents/bug-hunter.md` existe com frontmatter completo (`inheritCustomizations: false`, `inheritMcp: false`, tools explícitas), prompt enxuto (~65–80 linhas), as 4 fases de auditoria (Mapa/Entry-Points, Trace de Costuras, 8 Categorias Agnósticas incluindo Optimistic UI, Loading preso e os cenários concretos de estabilidade de layout ao clicar/mobile, Refutação Adversária com `WaitMsBeforeAsync: 10000`) e formato de saída exigindo Reprodução Concreta, Minimal Fix e `Test gap`.
- [ ] `antigravity/squad/skills/bug-hunt/SKILL.md` existe cobrindo os 3 modos de escopo (Feature/Fluxo, Modo `recent` por Git churn de 3 semanas + fallback de 30 commits + expansão de pares de costura, e Modo *Blackboard* priorizando 3–5 fluxos críticos em `docs/bug_hunt_report.md` ou `bug_hunt_report.md`), encerramento via `manage_subagents(Action="kill")` e menu `ask_question` adaptativo conforme o porte das correções (`code-implementer`, `plan-designer` ou `sparring`).
- [ ] `code-slop-auditor.md` e `system-design-auditor.md` incorporam o reforço cirúrgico de Refutação Adversária (sem obrigar `Test gap` onde geraria *test slop*), e `find-code-slop/SKILL.md` + `audit-system-design/SKILL.md` apontam claramente a fronteira com `bug-hunt`.
- [ ] `antigravity/squad/rules/AGENTS.md`, `antigravity/squad/plugin.json` (v1.24.0), `antigravity/squad/README.md` e `antigravity/README.MD` estão atualizados e sincronizados sem nenhum caminho local de usuário ou acoplamento a projeto específico.
