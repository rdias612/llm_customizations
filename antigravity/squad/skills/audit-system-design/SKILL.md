---
name: audit-system-design
description: >-
  Use esta skill quando o usuário solicitar auditar ou diagnosticar duplicação
  de regras e de conhecimento, coordenação repetida ou fragmentada, contratos
  frágeis, reinvenção de módulos existentes, baixa coesão ou complexidade
  estrutural sem benefício demonstrável em um repositório, domínio ou mudança
  (diagnóstico somente leitura; distinta de 'find-code-slop', que foca em higiene
  local, dead code, escape hatches, falhas silenciosas e comentários redundantes).
---

# Auditor de Arquitetura e Duplicação (`audit-system-design`)

Esta skill conduz um diagnóstico estrutural **estritamente *read-only*** sobre conhecimento duplicado, coordenação fragmentada entre camadas/fluxos, abstrações rasas, contratos frágeis e reinvenção de módulos existentes — isolando a investigação no subagente `system-design-auditor` e direcionando os achados aprovados para planejamento (`plan-designer`), refinamento de contrato/produto (`sparring`) ou apenas registro.

---

## Princípios de Operação
1. **Diagnóstico Sem Mutações**: Durante a auditoria, não edite código de produção, não crie planos e não altere arquivos de trabalho (exceto o relatório em disco quando solicitado em Modo *Blackboard*).
2. **Prova Antes de Recomendar**: Todo achado precisa identificar a decisão repetida/exposta, seus chamadores reais, o fluxo completo de estado/efeitos quando aplicável e passar pelo **Teste de Remoção** (*o que o consumidor deixa de precisar saber, decidir ou repetir?*).
3. **Sem Viés de Cota ou Autoria**: Avalie o custo concreto de mudança e coordenação sem atribuir autoria por estilo e sem preencher cota artificial de achados.

---

## Fluxo de Execução

### Passo 1: Delimitar o Escopo e o Modo de Saída
Identifique o recorte pedido pelo usuário (e eventuais candidatos ou dúvidas específicas apontadas por ele):
1. **Domínio, fluxo ou conjunto pequeno de módulos**: passe os arquivos/módulos e o contexto do fluxo diretamente ao `system-design-auditor`.
2. **Modo Delta (Alterações atuais ou diff de branch)**: obtenha os arquivos alterados via `git status --porcelain` e `git --no-pager diff HEAD --name-only` (ou contra a base solicitada, sem assumir `HEAD` se não houver commit inicial) e instrua o auditor a ler também os consumidores e implementações conectadas.
3. **Diretório amplo ou Repositório completo (Modo *Blackboard*)**:
   - Defina `<caminho_relatorio>` como `docs/system_design_audit_report.md` (se `docs/` existir) ou `system_design_audit_report.md` na raiz, mantendo a janela principal limpa.

### Passo 2: Executar Auditoria via `system-design-auditor`
Invoque `invoke_subagent`:
- `TypeName`: `"system-design-auditor"`
- `Role`: `"System Design & Duplication Auditor"`
- `Workspace`: `"inherit"`
- `Prompt`:
  - **Para escopo focado / Modo Delta**:
    > "Audite o escopo `<escopo>` (considerando eventuais candidatos/dúvidas do usuário: `<candidatos_ou_nenhum>`). Leia os chamadores e a implementação conectada, respeite o `AGENTS.md`/`GEMINI.md` local, aplique o Teste de Remoção, consulte histórico Git (*co-change*) quando ajudar e entregue o diagnóstico completo classificado em `Confirmado`, `A investigar` e `Descartado`, agrupado por causa-raiz, com links clicáveis, melhor ponto de partida e limites da análise."
  - **Para diretório amplo / Repositório completo**:
    > "Audite o escopo `<escopo>` (considerando eventuais candidatos/dúvidas do usuário: `<candidatos_ou_nenhum>`). Respeite o `AGENTS.md`/`GEMINI.md` local, aplique o Teste de Remoção e seu protocolo de confirmação, grave o relatório completo classificado em `Confirmado`, `A investigar` e `Descartado` em `<caminho_relatorio>` e retorne no chat apenas um resumo executivo (máx. 15 linhas) com as contagens, o melhor ponto de partida, os top 5 achados e os limites/domínios inspecionados."

### Passo 3: Apresentação e Decisão de Próximo Passo Acoplada (`kill` + `ask_question` no Mesmo Turno)
1. **Se não houver achados `Confirmado` ou `A investigar` acionáveis**: chame `manage_subagents(Action="kill")` e encerre mantendo apenas o parecer e os descartes explicados.
2. **Se houver achados acionáveis**: execute **no mesmo turno de `tool_calls`** `manage_subagents(Action="kill")` e `ask_question`, apresentando no texto dessa mesma resposta (**sem terminar o texto com pergunta aberta**) o diagnóstico consolidado (com link clicável `[system_design_audit_report.md](file:///<caminho_relatorio>)`, caso gerado em disco), destacando `Confirmado`, `A investigar`, `Descartado` e limites da análise, e ajustando a 1ª opção `(Recommended)` em `ask_question`:
   - Se houver achados **`Confirmado`** claros sem ambiguidade de regra de produto:
     - `"(Recommended) Gerar plano de refatoração em plans/ para os achados Confirmados (plan-designer)"`
     - `"Refinar regras/contratos em dúvida com sparring (itens A investigar)"` *(incluir quando houver itens `A investigar` ligados a decisão de produto)*
     - `"Manter apenas o diagnóstico (não alterar código)"`
   - Se dominarem hipóteses **`A investigar`** que dependam de decisão de produto/contrato:
     - `"(Recommended) Refinar regras/contratos em dúvida com sparring"`
     - `"Gerar plano em plans/ apenas para os achados Confirmados (plan-designer)"` *(se houver algum confirmado)*
     - `"Manter apenas o diagnóstico (não alterar código)"`
   - *(Apenas se houver simplificação pontual isolada, `Confirmado` e sem mudança de contrato externo)*: você pode incluir a opção `"Aplicar apenas simplificações locais pontuais via code-implementer"`.

### Passo 4: Encaminhamento (Se Autorizado)
Nunca edite arquivos de produção diretamente no agente principal:
- **Se escolher gerar plano (`plan-designer`)**: inicie o fluxo da skill `plan-designer` consumindo exclusivamente os achados `Confirmado` aprovados pelo usuário (e `<caminho_relatorio>` se existir).
- **Se escolher `sparring`**: inicie o fluxo da skill `sparring` ancorado nas hipóteses listadas em `A investigar` e nos arquivos/contratos mapeados.
- **Se escolher simplificação pontual isolada**: delegue exclusivamente os itens `Confirmado` locais ao `code-implementer` (`Workspace: "inherit"`), exigindo preservação dos contratos externos e execução da verificação do projeto, encerrando o subagente com `manage_subagents(Action="kill")` ao concluir.
