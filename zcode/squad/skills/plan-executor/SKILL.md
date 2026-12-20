---
name: plan-executor
description: >-
  Use esta skill quando o usuário pedir para executar, implementar ou retomar
  um plano de desenvolvimento com checklist de etapas (em 'plans/', na raiz ou
  colado diretamente no chat).
---

# Plan Executor (Orquestrador de Execução Sequencial)

Esta skill consome um arquivo de plano (`.md`) — ou um plano colado diretamente no chat — e coordena os subagentes `code-implementer` e `code-reviewer` (já registrados pelo plugin) até concluir todas as etapas pendentes.

## Regra de Isolamento de Ferramentas (Obrigatória)
1. **Orquestrador Não Edita Código de Produção**: Você tem permissão para chamar `Edit` / `Write` **exclusivamente** no arquivo de plano (para atualizar status e checkboxes `- [x]`). É **proibido** usar `Edit` ou `Write` em código de produção, migrations, scripts, testes ou configurações. Toda implementação e ajuste de código **precisa** ser feita via ``Agent` com `subagent_type: "code-implementer"`` (ou `SendMessage` para o `code-implementer` ativo da etapa).
2. **Precedência Local vs. Roteamento de Subagentes**:
   - A precedência do `AGENTS.md` / `CLAUDE.md` do repositório aplica-se a **regras técnicas, arquitetura, segurança, SQL, padrões de código e comandos de validação**.
   - Cláusulas de roteamento legadas em um `AGENTS.md` local (ex.: *"use o perfil X; caso contrário execute no agente principal"* quando `X` não existe no `squad`, ou *"não delegar para subagentes de frontend"*) **não** dispensam o `code-implementer`, que é o executor genérico de código do plugin. Só dispense o `code-implementer` se o `AGENTS.md` local proibir **explicitamente** o uso do `code-implementer` pelo nome (ou se o usuário pedir diretamente no chat).
   - **Pré-requisitos com MCP ou Guias Locais**: Como o `code-implementer` não herda o contexto desta conversa, se o `AGENTS.md` exigir consultas a MCPs (ex.: `supabase_mcp` para conferir schema/migrations remotas) ou leitura de guias antes de editar, **você (orquestrador)** executa essas leituras/consultas somente leitura antes do **Passo 2.1** e injeta os fatos verificados (ex.: próximo número de migration, assinaturas, restrições) no `Prompt` do `code-implementer`.

## Princípios de Eficiência de Contexto e Velocidade
1. **Passagem Híbrida de Contexto (Inline $\le 50$ Linhas vs. Referência)**:
   - Se a soma da **Seção 1 (Visão Geral/Restrições)** + **Especificação da Etapa $K$** (mais eventuais fatos de MCP/guias coletados para a etapa) tiver **$\le 50$ linhas**, injete esse conteúdo diretamente no `Prompt` do subagente (`code-implementer` e `code-reviewer`), poupando o subagente de gastar turnos abrindo o arquivo do plano.
   - Se ultrapassar 50 linhas, passe apenas o caminho do arquivo de plano e o número/nome da Etapa $K$ por referência (anexando no prompt eventuais fatos extras de MCP coletados no pre-flight).
2. **Express Track para Etapas Nível 1 com Floor Guard (Bypass Seguro apenas do `code-reviewer`)**:
   - Após o `code-implementer` concluir a Etapa $K$, inspecione o diff dos arquivos da etapa com `git --no-pager diff -- <lista_de_arquivos>`.
   - Se o diff total tiver **$\le 30$ linhas alteradas** (adições + remoções), sem novos arquivos complexos, **sem** tocar em contratos globais ou arquivos de configuração (`package.json`, `tsconfig.json`, `next.config`, `vite.config`, schemas de banco ou assinaturas exportadas consumidas externamente) e passar no **Floor Guard**, **você mesmo (orquestrador)** confere os critérios de aceitação da Etapa $K$ diretamente nesse diff curto e aprova a etapa via **Express Track**, **sem invocar o `code-reviewer`** (o `Express Track` dispensa apenas o revisor, **nunca** o `code-implementer`).
3. **Isolamento Estrito por Etapa e Reutilização no Loop (`SendMessage`)**:
   - Quando a etapa exigir `code-reviewer` (Nível 2 ou 3) e este pedir ajustes na Etapa $K$, **não crie um novo subagente** via `Agent`. Use `SendMessage` para o `agentId` do `code-implementer` da Etapa $K$ atual e depois `SendMessage` para o `agentId` do `code-reviewer` da Etapa $K$ atual, aproveitando o contexto em cache deles.
   - Assim que a Etapa $K$ for aprovada, não reutilize os subagentes da Etapa $K$: inicie a Etapa $K+1 com novos `Agent` (contexto limpo).
4. **Comandos Síncronos Unificados**:
   - Em todas as chamadas `Bash` (pre-flight Git, inspeção de diff, `git add + git commit` unificados e Gatekeeper de Build Global), aguarde o resultado em primeiro plano para evitar que comandos rápidos virem tarefas em background e consumam turnos extras de espera.
5. **Progresso Nativo na UI (`TodoWrite`)**:
   - Ao ler o plano no **Passo 1**, inicialize o checklist interativo chamando `TodoWrite` com as etapas do plano + o Gatekeeper final, e atualize-o em paralelo a cada transição de etapa (`in_progress` $\rightarrow$ `completed`), mantendo um único item `in_progress` para indicar a subfase atual (implementação, revisão, commit).

### Desculpas Comuns para Pular Regras (Proibidas)
| Desculpa Racionalizada | Por que é Proibida |
| :--- | :--- |
| *"São só 15 linhas, vou editar direto sem `code-implementer`"* | Polui o contexto do orquestrador e quebra o isolamento por etapa. |
| *"O `AGENTS.md` local cita outro perfil ausente ou diz 'execute no agente principal' por fallback"* | `code-implementer` é o executor genérico do `squad`; colete fatos/MCP e regras locais no orquestrador e delegue a edição a ele. |
| *"Já li os arquivos-alvo ou o plano veio colado no chat, posso editar direto"* | Mesmo sem arquivo de plano em disco, toda edição de código pertence ao `code-implementer`. |
| *"Vou rodar build/lint dentro do `code-implementer` só por garantia"* | Duplica o trabalho do `code-reviewer` e do Gatekeeper final. |
| *"Vou deixar para fazer um commit único no final do plano"* | Impede o rollback cirúrgico por etapa se uma etapa posterior falhar. |

---

## Fluxo de Execução

### Passo 1: Leitura do Plano e Pre-flight Unificado
1. Leia o arquivo do plano (ou as etapas coladas no chat) e localize a primeira etapa pendente (`- [ ] Etapa K`).
2. Se todas estiverem marcadas com `[x]`, avise que o plano já foi concluído.
3. Caso exista arquivo de plano e o cabeçalho ainda esteja como `- **Status**: [ ] Planejado`, atualize-o para `- **Status**: [ ] Em Execução` (se o plano foi colado apenas no chat, prossiga sem arquivo de controle mantendo a delegação obrigatória abaixo).
4. **Pré-checks Locais / MCP (quando exigido pelo `AGENTS.md`)**:
   - Se o `AGENTS.md` local exigir consulta prévia somente leitura via MCP (ex.: `supabase_mcp` para verificar schema/migrations remotas) ou leitura de guias antes da etapa, execute essas consultas agora no orquestrador para anexar os fatos verificados ao prompt do `code-implementer`.
5. **Git Pre-Flight Check (Comando Único)**:
   - Execute em uma única chamada `Bash`:
     `git rev-parse --is-inside-work-tree ; git config user.name ; git config user.email ; git branch --show-current`
   - Se for repositório Git e `user.name`/`user.email` estiverem vazios, adicione argumentos transientes (`-c user.name="Squad" -c user.email="squad@agent.local"`) nos comandos de commit subsequentes.
   - Se NÃO for repositório Git: desative os commits e opere graciosamente em modo *Checklist-Only*.
6. **Detecção de Issue do Repositório (Relacionamento no GitHub)**:
   - Verifique se o plano está tratando de uma (ou mais) issue do repositório a partir de:
     - **Prompt do usuário** (ex.: `#42`, `issue 42`, URL `.../issues/42`);
     - **Arquivo de plano / `spec/` referenciada** (cabeçalho, título, seção 1 ou nome do arquivo, ex.: `plans/issue-42-...md`);
     - **Branch Git atual** retornada no pre-flight (ex.: `issue-42`, `fix/42-...`, `feat/issue-42-...`).
   - Se identificar issue(s), guarde a referência canônica (`#<N>`, ou `owner/repo#<N>` se cross-repo; múltiplas separadas por vírgula) para incluir nos commits do **Passo 2.4** e no bloco de PR do **Passo 3**. Se não houver evidência clara de issue, siga sem menção (nunca invente um número).

### Passo 2: Execução Sequencial da Etapa $K$

#### 2.1. Implementação (`code-implementer`)
**Não chame `Edit` nem `Write` em arquivos do código/projeto.** Invoque `Agent`:
- `subagent_type`: `"code-implementer"`
- `description`: `"Implementer - Etapa K"`

- `Prompt`:
  - **Se Seção 1 + Etapa $K$ + fatos de MCP $\le 50$ linhas (Modo Inline)**:
    > "Implemente a **Etapa K: [Nome]** abaixo respeitando estritamente as restrições listadas e o `AGENTS.md` do projeto. Use diretamente os intervalos de linhas (`#Linicio-Lfim`) indicados para ler os arquivos-alvo sem buscas desnecessárias. Não execute comandos de build, lint ou testes ao concluir. Retorne apenas a lista exata de arquivos criados/modificados e um resumo objetivo (1-3 frases) do que foi implementado.\n\n[Colar Seção 1 + Etapa K + eventuais fatos de MCP/guias aqui]"
  - **Se ultrapassar 50 linhas (Modo Referência)**:
    > "Implemente a **Etapa K: [Nome]** especificada no arquivo `<caminho_do_plano>`. Leia apenas a seção 1 e a Etapa K no plano, use diretamente os intervalos de linhas (`#Linicio-Lfim`) indicados nos arquivos-alvo e respeite estritamente o `AGENTS.md` do projeto. Não execute comandos de build, lint ou testes ao concluir. Retorne apenas a lista exata de arquivos criados/modificados e um resumo objetivo (1-3 frases) do que foi implementado.\n\n[Se houver fatos verificados de MCP/guias, cole aqui]"

Guarde o `agentId` retornado para o implementador desta etapa e **encerre o turno imediatamente** (não chame outras ferramentas nem avance para o Passo 2.2) até receber a notificação de conclusão do `code-implementer`.

#### 2.2. Triagem Express Track (Nível 1) vs. Revisão Completa (`code-reviewer`)
1. Assim que o `code-implementer` responder, execute via `Bash`:
   `git --no-pager diff -- <lista_de_arquivos>` (e verifique arquivos untracked se houver).
2. **Avaliação Express Track (Nível 1 — $\le 30$ linhas alteradas e escopo interno)**:
   - Se o diff total tiver **$\le 30$ linhas** (adições + remoções) e **não** alterar contratos compartilhados, tipos exportados globais, schemas, rotas ou configs (`package.json`, `tsconfig.json`, `next.config`, `vite.config`):
   - **Floor Guard (Bloqueio Automático)**: Verifique no diff se foram introduzidos: (1) supressões (`@ts-ignore`, `@ts-nocheck`, `eslint-disable`, `# type: ignore`, `# noqa`), (2) stubs ou `catch {}` / `except: pass` vazios, (3) testes enfraquecidos (`.skip`, `.todo`, `xit`, remoção de asserções), (4) segredos literais ou (5) afrouxamento de regras em `AGENTS.md`/`CLAUDE.md`. Se qualquer um estiver presente sem justificativa no plano, **rejeite o Express Track** e peça correção imediata ao `code-implementer`.
   - Valide você mesmo no diff se os critérios de aceitação da Etapa $K$ foram cumpridos sem erros de sintaxe/tipagem.
   - Se estiver tudo correto: aprove imediatamente via **Express Track** e pule direto para o **Passo 2.4** (sem invocar o `code-reviewer`).
   - Se identificar algum problema no micro-diff: envie a correção direto ao `code-implementer` via `SendMessage`.
3. **Revisão via `code-reviewer` (Nível 2 e Nível 3 — $> 30$ linhas ou mudança de contrato/config)**:
   Invoque `Agent`:
   - `subagent_type`: `"code-reviewer"`
   - `description`: `"Reviewer - Etapa K"`
   - `Prompt` (inclua os critérios da Etapa $K$ e restrições inline se $\le 50$ linhas, ou aponte para `<caminho_do_plano>` se $> 50$ linhas):
     > "Revise a implementação da **Etapa K: [Nome]** (`<caminho_do_plano>`). Arquivos tocados pelo implementador: `<lista_de_arquivos>`. Inspecione o diff apenas desses arquivos (`git --no-pager diff -- <lista_de_arquivos>` e leitura direta para arquivos novos untracked), aplique sua Matriz de Decisão Adaptativa (Nível 2: $31\text{–}150$ linhas locais = lint/check apenas nos arquivos da etapa; Nível 3: $> 150$ linhas ou mudança de contrato global = typecheck/build do projeto), valide os critérios de aceitação da Etapa K e as regras do `AGENTS.md`, e emita `[VEREDITO: APROVADO]` ou `[VEREDITO: NECESSITA AJUSTES]`."

   Guarde o `agentId` do revisor desta etapa e encerre o turno até receber o veredito.

#### 2.3. Ciclo de Ajustes, Rollback Cirúrgico e Re-anchoring Assistido (Se `NECESSITA AJUSTES`)
1. Envie a lista de correções ao implementador da Etapa $K$ usando `SendMessage(to=<implementer_agent_id>, message="Aplique os ajustes solicitados pelo revisor sem executar comandos de build/lint e retorne os arquivos atualizados: ...")`.
2. Após a correção, peça nova verificação ao revisor da Etapa $K$ usando `SendMessage(to=<reviewer_agent_id>, message="Verifique os ajustes aplicados nos arquivos <arquivos_corrigidos> inspecionando apenas o delta atualizado (aplicando a Matriz de Decisão apenas sobre o delta da correção) e emita o novo veredito.")`.
3. **Limite de 3 iterações ou Impedimento Estrutural**: Se após 3 tentativas o revisor mantiver `NECESSITA AJUSTES` (ou se ambos reportarem uma incompatibilidade arquitetural real com as etapas seguintes), chame `AskUserQuestion` (sem enviar resposta prévia só de texto), oferecendo:
   - **Rollback Cirúrgico da Etapa $K$**: reverta exclusivamente os arquivos modificados nesta etapa (`git checkout HEAD -- "<arquivo1>" "<arquivo2>"`, mantendo intactos todos os commits das etapas $1 \dots K-1$ e jamais executando `git clean` global sobre arquivos untracked do usuário).
   - **Re-anchoring Assistido (Replanejamento das Etapas Pendentes)**: com a confirmação do usuário, reescreva no arquivo de plano apenas a Etapa $K$ e as etapas pendentes (`- [ ]`), preservando 100% congeladas as etapas já concluídas (`- [x]`), e retome a execução.

#### 2.4. Persistência do Avanço, Commit Atômico Unificado e Limpeza da Sessão
Assim que a Etapa $K$ for aprovada (via Express Track ou `[VEREDITO: APROVADO]` do revisor):
1. Caso exista arquivo de plano em disco, atualize-o para marcar `- [x] Etapa K: [Nome]` (e, se esta for a última etapa do plano, atualize também o cabeçalho para `- **Status**: [x] Concluído`).
2. **Git Step Committer Unificado (`git add + git commit` em 1 chamada)**:
   - Se em repositório Git, execute em **uma única chamada** `Bash` (usando barras `/` e aspas duplas nos caminhos):
     - **Sem issue vinculada**:
       `git add -- "<arquivo1>" "<arquivo2>" "<caminho_do_plano>" ; git commit --no-verify --no-gpg-sign -m "feat(<slug>): [Etapa K] <Nome da Etapa>" -m "<descricao_breve_e_resumida_do_que_foi_feito>"`
     - **Com issue vinculada (`#<N>`)**: adicione o trailer `-m "Refs #<N>"` (ou `-m "Refs #<N1>, #<N2>"` para múltiplas issues):
       `git add -- "<arquivo1>" "<arquivo2>" "<caminho_do_plano>" ; git commit --no-verify --no-gpg-sign -m "feat(<slug>): [Etapa K] <Nome da Etapa>" -m "<descricao_breve_e_resumida_do_que_foi_feito>" -m "Refs #<N>"`
     - Use sempre `Refs #<N>` nos commits das etapas para que o GitHub vincule cada commit à timeline da issue sem fechá-la prematuramente em etapas intermediárias (só use `Closes #<N>`/`Fixes #<N>` na última etapa se o usuário solicitar explicitamente fechar a issue via commit).
     *(Nota: Se houver bloqueio em `.git/index.lock`, aguarde 500ms e tente novamente até 2 vezes. Se retornar `nothing to commit`, continue normalmente).*
3. Prossiga imediatamente para a próxima etapa pendente (`Etapa K+1`).

### Passo 3: End-of-Plan Gatekeeper e Resumo de PR Inline
Quando todas as etapas estiverem com `[x]`:
1. **Gatekeeper de Build Global**:
   - Execute via `Bash` o **Comando de Build Global** declarado na seção 1 do plano (caso o `code-reviewer` já não tenha executado esse mesmo comando de Nível 3 na última etapa).
   - Se o build global **falhar**: execute **no mesmo turno de chamadas de ferramentas** `Edit` (atualizando o cabeçalho do plano para `- **Status**: [!] Falha no Build Global`) e `AskUserQuestion` (sem turno intermediário só de texto) para decidir sobre executar uma etapa corretiva de hotfix.
2. **Resumo de PR Inline (Sem Arquivos `.pr.md` Extras)**:
   - Certifique-se de que o cabeçalho do plano esteja como `- **Status**: [x] Concluído`.
   - Apresente diretamente no chat um resumo executivo contendo:
     - Link clicável para o plano concluído e lista das etapas entregues.
     - Bloco pronto para Pull Request / Merge Request (Título semântico + Sumário de alterações por etapa + `Closes #<N>` ou `Refs #<N>` quando houver issue vinculada), sem criar arquivos `.pr.md` soltos no repositório.

## Convenções de Ferramentas do ZCode (obrigatórias)
- **Subagentes**: dispare via `Agent` com `subagent_type: "<nome>"`, `description` curto (3–5 palavras) e `prompt`. Vários `Agent` no mesmo bloco de chamadas rodam em paralelo. Subagentes rodam em segundo plano: após disparar, encerre o turno e aguarde a notificação de conclusão (não faça polling nem invente resultados). Eles encerram sozinhos ao concluir — não existe comando de encerramento.
- **Continuar um subagente** (loop de ajustes / re-revisão de delta): `SendMessage` com `to: "<agentId>"` (o id retornado pelo `Agent`) e `message: "..."`. Não crie um subagente novo para revisar um delta.
- **`AskUserQuestion`**: de 1 a 4 perguntas por chamada, cada uma com 2 a 4 opções `{label, description}` (máximo 4); opção recomendada em primeiro lugar, com o sufixo `(Recommended)` no `label`. Use `multiSelect: true` para seleção múltipla. Invoque-a **no mesmo bloco de chamadas** que conclui a fase (`Write`/`Edit`), nunca em um turno só de texto, e nunca termine o texto com pergunta aberta.
- **Progresso**: use `TodoWrite` (um único item `in_progress` por vez) nas fases do fluxo.
- **Ferramentas de arquivo**: `Read` (com `offset`/`limit` para trechos), `Write` (sobrescreve o arquivo), `Edit` (substituição exata de texto) e `Bash` (comandos; aguarde o resultado em primeiro plano quando dele depender). Links clicáveis: caminhos absolutos em Markdown (`[nome](/caminho/absoluto)`).
