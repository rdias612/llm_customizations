---
name: find-code-slop
description: >-
  Use esta skill quando o usuário solicitar detectar, auditar ou limpar
  "code slop" (código inchado, abstrações prematuras, comentários óbvios ou
  redundantes, escape hatches de tipagem, test slop, dead code ou falhas
  silenciosas) no repositório, nas alterações do Git ou em arquivos/trechos
  colados no chat. (Para duplicação estrutural de regras, coordenação repetida
  ou contratos frágeis entre módulos, use 'audit-system-design').
---

# Detector e Auditor de Code Slop (`find-code-slop`)

Esta skill identifica e limpa cirurgicamente **code slop** tático — falhas silenciosas, *escape hatches* de tipagem (`any`/`# type: ignore`), abstrações prematuras, *test slop*, código morto e **comentários/docstrings óbvios ou redundantes** (para removê-los ou melhorá-los explicando o *porquê* e os contratos) — mantendo a janela de contexto principal limpa através do subagente `code-slop-auditor` e delegando a limpeza autorizada ao `code-implementer`.

---

## Fluxo de Execução

### Passo 1: Delimitar o Escopo e o Modo de Saída
Identifique o escopo solicitado pelo usuário:
1. **Arquivo único pequeno**: você pode inspecioná-lo diretamente ou delegar ao `code-slop-auditor`.
2. **Modo Delta (Alterações da branch / working tree atual)**: quando o usuário pedir para auditar o que foi alterado recentemente, defina o escopo como os arquivos modificados (*staged* e *unstaged*) e novos (*untracked*) obtidos via `git status --porcelain` e `git --no-pager diff HEAD --name-only` (sem assumir `HEAD` em repositório sem commit inicial).
3. **Diretório amplo ou Repositório completo (Modo *Blackboard*)**:
   - Delegue obrigatoriamente ao subagente `code-slop-auditor`.
   - Defina `<caminho_relatorio>` como `docs/slop_audit_report.md` (se a pasta `docs/` existir) ou `slop_audit_report.md` na raiz, para que o subagente persista o laudo completo em disco sem estourar a janela de contexto principal.

### Passo 2: Executar Auditoria via `code-slop-auditor`
Invoque `invoke_subagent` (passando apenas a referência de escopo e saída, sem duplicar as regras já presentes no prompt de sistema do agente):
- `TypeName`: `"code-slop-auditor"`
- `Role`: `"Code Slop Auditor"`
- `Workspace`: `"inherit"`
- `Prompt`:
  - **Para escopo focado / Modo Delta**:
    > "Audite o escopo `<escopo>` aplicando sua estratégia Search-First & Tool-Assisted, o Teste de Remoção em wrappers/abstrações e seus limites anti-falso-positivo (sem atribuir autoria por estilo e preservando melhorias acionáveis em comentários redundantes). Respeite o `AGENTS.md` local (se existir) e retorne o relatório completo agrupado por causa-raiz, classificando gravidade (`🔴 Crítico`, `🟡 Moderado`, `🟢 Cosmético`) e confiança (`Confirmado`, `A investigar`, `Descartado`), com links clicáveis, linhas exatas, evidências e limites da análise."
  - **Para diretório amplo / Repositório completo**:
    > "Audite o escopo `<escopo>` aplicando sua estratégia Search-First & Tool-Assisted, o Teste de Remoção em wrappers/abstrações e seus limites anti-falso-positivo (sem atribuir autoria por estilo e preservando melhorias acionáveis em comentários redundantes). Respeite o `AGENTS.md` local (se existir), salve o relatório completo agrupado por causa-raiz em `<caminho_relatorio>` (separando gravidade de `Confirmado` / `A investigar` / `Descartado` e registrando os limites da análise) e retorne no chat apenas o resumo executivo (máx. 15 linhas) com a contagem por severidade/confiança e os top 5 achados confirmados mais críticos."

### Passo 3: Apresentação e Decisão de Limpeza Acoplada (`kill` + `ask_question` no Mesmo Turno)
1. **Se houver zero achados ou nenhum item `Confirmado` acionável**: chame `manage_subagents(Action="kill")` e encerre na resposta seguinte apenas com o parecer estruturado (zero achados é um resultado válido).
2. **Se houver achados `Confirmado` acionáveis**: execute **no mesmo turno de `tool_calls`** `manage_subagents(Action="kill")` e `ask_question`, apresentando no texto dessa mesma resposta (**sem terminar o texto com pergunta aberta**) o resultado estruturado (e o link clicável para `[slop_audit_report.md](file:///<caminho_relatorio>)`, caso tenha sido gerado em disco) com o que está **`Confirmado`**, **`A investigar`**, **`Descartado`** e os limites da análise, oferecendo em `ask_question`:
   - `"(Recommended) Limpar apenas os itens Confirmado (🔴 Crítico e 🟡 Moderado)"`
   - `"Limpar todos os itens Confirmado (🔴 Crítico, 🟡 Moderado e 🟢 Cosmético, incluindo melhoria/remoção de comentários redundantes)"`
   - `"Gerar um plano estruturado em plans/cleanup-slop.md (recomendado se envolver muitos arquivos)"`
   - `"Manter apenas o relatório (não alterar código)"`

### Passo 4: Execução Delegada da Limpeza (Se Autorizada)
Nunca edite múltiplos arquivos de produção diretamente no agente principal e **nunca** envie itens `A investigar` para remoção automática sem confirmação prévia:
- **Se o usuário escolher gerar um plano**: siga o fluxo da skill `plan-designer` criando `plans/cleanup-slop.md` a partir dos achados `Confirmado` aprovados.
- **Se o usuário autorizar a limpeza imediata**:
  1. Invoque o subagente `code-implementer` (`Workspace: "inherit"`) passando exclusivamente os achados `Confirmado` na severidade aprovada (`🔴 + 🟡` ou `Todos`), os arquivos/linhas exatos (ou `<caminho_relatorio>`), exigindo 100% de preservação dos contratos externos/fronteiras de segurança e execução do comando de build/testes/typecheck do projeto ao final. No caso de comentários `🟢 Cosmético`, instrua remover apenas comentários narrativos/óbvios e melhorar os necessários para explicar apenas o *porquê* ou invariantes não óbvias.
  2. Encerre o `code-implementer` com `manage_subagents(Action="kill")` após a conclusão e apresente o resumo dos arquivos limpos e o status de verificação (`PASSED`).
