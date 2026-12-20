---
name: plan-debater
description: >-
  Use esta skill quando o usuário pedir para validar, estressar, auditar ou submeter
  um plano de implementação a um debate técnico adversário (Red Team vs. Blue Team com Árbitro)
  antes da execução, seja um arquivo em 'plans/' ou um plano colado diretamente no chat.
---

# Orquestrador de Debate Adversário (`plan-debater`)

Esta skill coordena uma sessão de estresse e validação técnica em 3 fases (`plan-red-team` $\rightarrow$ `plan-blue-team` $\rightarrow$ `plan-referee`) sobre um plano de implementação em markdown, garantindo que o plano seja blindado contra falhas reais sem cair na armadilha da sobre-engenharia ou de cenários abstratos fora da escala do projeto.

---

## Princípios e Arquitetura *Blackboard*

1. **Diretório `discussao/<slug>/` Isolado por Plano**:
   - Todo o histórico e os artefatos do debate são gerados dentro do diretório `discussao/<slug>/` na raiz do workspace (onde `<slug>` é o nome base do arquivo do plano sem extensão), evitando sobrescrever debates de outros planos.
2. **Zero Inchaço de Contexto e Passagem por Referência**:
   - Cada subagente lê e escreve diretamente nos artefatos em disco (`Write`) e **nunca** modifica código de produção nem o arquivo do plano original (cuja edição cabe exclusivamente ao orquestrador no Passo 5).
   - Não duplique nos prompts de invocação as regras extensas que já constam nos system prompts de cada subagente; passe apenas os caminhos de referência (`<caminho_plano>`, `<red_artifact>`, `<blue_artifact>`, `<referee_artifact>`) e o objetivo direto da fase.
   - Os subagentes retornam apenas resumos executivos curtos (até 10–12 linhas) para o agente orquestrador.
3. **Estrutura Canônica Unificada, Evidência Real e Teto de Ruído**:
   - Todos os pontos debatidos compartilham a mesma numeração sequencial (`[ITEM-01]`, `[ITEM-02]`, etc., limitados aos 5–7 mais críticos), exigem comprovação com caminho e linha/símbolo no código (`caminho/arquivo.ext:L123`) e mantêm contexto autossuficiente nos três arquivos gerados.
4. **Regra de Ouro da Realidade, Escala e Invariante de Build**:
   - Cenários abstratos, puramente teóricos ou de escala desproporcional à realidade atual do projeto são expressamente rejeitados.
   - O debate verifica se as etapas propostas preservam a compilação/build do projeto ao final de cada etapa individual ($1 \rightarrow N$).
5. **Transparência Visual Obrigatória (Artefato de UI, Progresso Vivo & Links Clicáveis)**:
   - Use `TodoWrite` (4 passos: Red Team, Blue Team, Arbitragem e Decisão/Aplicação) em paralelo a cada fase para manter o progresso visível na UI.
   - Ao concluir a arbitragem, o orquestrador grava obrigatoriamente o **relatório consolidado do debate** em `discussao/<slug>/00-relatorio.md` e o apresenta no chat (link clicável + tabela sintética).
   - Todas as perguntas interativas (`AskUserQuestion`) e mensagens de chat DEVEM conter links clicáveis (caminhos absolutos) para os artefatos de `discussao/<slug>/` e contextualização rica de cada item (etapa, operação e arquivo:linha).

---

## Fluxo de Execução

### Passo 1: Localização do Plano, da Spec Associada e Preparação do Ambiente
1. **Identifique o plano-alvo e a Spec (`spec/`), se existir**:
   - Use o caminho informado pelo usuário ou busque o plano mais recente no diretório `plans/` (ou arquivos `plano_*.md` na raiz).
   - Defina `<caminho_plano>` e extraia `<slug>` (ex.: `plans/autenticacao-jwt.md` $\rightarrow$ `autenticacao-jwt`).
   - Verifique se existe um arquivo `spec/<slug>.md` (ou uma spec referenciada no plano) e defina `<caminho_spec>` quando houver, para que os agentes validem também a aderência ao desejo, fora de escopo e critérios de aceite.
2. **Defina os caminhos dos artefatos (em `discussao/<slug>/`)**:
   - `<red_artifact>`: `discussao/<slug>/01-red-team.md`
   - `<blue_artifact>`: `discussao/<slug>/02-blue-team.md`
   - `<referee_artifact>`: `discussao/<slug>/03-arbitragem.md`

---

### Passo 2: Fase 1 — Ataque Técnico (`plan-red-team`)
Invoque `Agent`:
- `subagent_type`: `"plan-red-team"`
- `description`: `"Plan Red Team"`

- `Prompt`:
  > "Audite o plano de implementação em `<caminho_plano>` confrontando-o com o código real do repositório, com `<caminho_spec>` (se existir) e com o `AGENTS.md` (se existir). Siga rigorosamente suas diretrizes: ignore justificativas em prosa do plano (*strip reasoning*), aplique o filtro de escala real, valide a invariante de build entre etapas $1 \rightarrow N$ (checando chamadores externos / *Expand–Contract*), cite evidência `arquivo:linha` e respeite o teto de 5 a 7 itens `[BLOQUEANTE]`/`[MODERADO]` (ou 0 críticas se impecável).
  > 
  > Persista o relatório completo em `<red_artifact>` usando `Write` e retorne apenas o sumário executivo com os títulos e severidades (máx. 10 linhas)."

- **Curto-Circuito (Zero Críticas)**: Se o `plan-red-team` reportar **0 críticas**, execute **em um único turno de chamadas de ferramentas** (`Write` + `Edit` + `AskUserQuestion`):
  1. `Write`: Grave `discussao/<slug>/00-relatorio.md` (título *Debate Técnico: Plano Aprovado sem Ressalvas*) com o conteúdo de `<red_artifact>`.
  2. `Edit`: Atualize o cabeçalho de `<caminho_plano>` adicionando `- **Debate Técnico**: Aprovado sem ressalvas pelo Red Team`.
  3. `AskUserQuestion`: Consulte o usuário oferecendo `"Executar o plano agora (plan-executor) (Recommended)"` ou `"Apenas manter o plano aprovado salvo em plans/"` (com links clicáveis, caminhos absolutos, para `<caminho_plano>` e `00-relatorio.md`; sem enviar turno prévio só de texto).

---

### Passo 3: Fase 2 — Defesa Pragmática (`plan-blue-team`)
Após a conclusão do `plan-red-team`, invoque `Agent`:
- `subagent_type`: `"plan-blue-team"`
- `description`: `"Plan Blue Team"`

- `Prompt`:
  > "Leia o plano original em `<caminho_plano>`, `<caminho_spec>` (se existir) e as críticas do Red Team em `<red_artifact>`. Responda a cada `[ITEM-XX]` seguindo suas diretrizes de defesa pragmática (KISS/YAGNI, evidências concretas no código atual e concessão honesta com mitigação minimalista quando a falha for real).
  > 
  > Persista a defesa completa em `<blue_artifact>` usando `Write` e retorne apenas o sumário com o status de cada item (`REBATIDO`, `CONCEDIDO` ou `PARCIALMENTE CONCEDIDO`)."

---

### Passo 4: Fase 3 — Julgamento Neutro (`plan-referee`)
Após a conclusão do `plan-blue-team`, invoque `Agent`:
- `subagent_type`: `"plan-referee"`
- `description`: `"Technical Referee & Tech Lead"`

- `Prompt`:
  > "Julgue o debate técnico lendo o plano em `<caminho_plano>`, `<caminho_spec>` (se existir), o ataque em `<red_artifact>` e a defesa em `<blue_artifact>`. Inspecione o código real em caso de divergência factual e aplique suas diretrizes de julgamento (descarte de cenários abstratos/fora de escala, rejeição de falsas concessões que introduzam sobre-engenharia, preferência por *prefactoring* simples quando aplicável e classificação de reversibilidade `⚠️ Irreversível` vs. `🔄 Reversível`).
  > 
  > Persista o veredito final estruturado nas 2 seções obrigatórias (Críticas Aceitas vs. Críticas Ignoradas) em `<referee_artifact>` usando `Write`. Retorne apenas o balanço final e o resumo dos pontos julgados procedentes."

---

### Passo 5: Geração do Relatório Consolidado e Decisão Interativa Acoplada (`Write` + `AskUserQuestion` no Mesmo Turno)

> **Regra Inegociável de Acoplamento**: Assim que você ler `<referee_artifact>` (`discussao/<slug>/03-arbitragem.md`), execute `Write` (relatório `00-relatorio.md`) e `AskUserQuestion` **juntos no mesmo turno de chamadas de ferramentas**. **Nunca** chame `Write` sozinho em um turno para tentar resumir o debate e chamar `AskUserQuestion` no turno seguinte (re-resumir o relatório em texto longo leva o modelo a encerrar o turno sem abrir a pergunta).

#### 5.1. Lote Único Pós-Leitura de `03-arbitragem.md`
Logo após ler `<referee_artifact>`, dispare **na mesma resposta**:
1. **`Write` (Relatório Consolidado)**: Grave `discussao/<slug>/00-relatorio.md` (título *Relatório de Arbitragem Técnica: Veredito Final do Debate sobre <slug>*), estruturado com:
   - **Navegação de Arquivos no Repositório**:
     ```markdown
     > **Artefatos do Debate no Diretório `discussao/<slug>/`**:
     > - [01-red-team.md](<workspace_path>/discussao/<slug>/01-red-team.md) — Ataque técnico e riscos reais
     > - [02-blue-team.md](<workspace_path>/discussao/<slug>/02-blue-team.md) — Defesa pragmática e contra-argumentações
     > - [03-arbitragem.md](<workspace_path>/discussao/<slug>/03-arbitragem.md) — Veredito do Árbitro e plano de edição
     > - [Plano de Implementação](<workspace_path>/<caminho_plano>) — Documento base em análise
     ```
   - **Tabela Sintética do Debate**:
     | Item | Alvo no Plano | Evidência | Veredito | Reversibilidade | Operação no Plano |
     | :--- | :--- | :--- | :--- | :--- | :--- |
     | `[ITEM-01]` ... | Etapa X | `arquivo:Lxx` | PROCEDENTE | `⚠️ Irreversível` / `🔄 Reversível` | MODIFICAR ETAPA X |
   - **Seção 1: Críticas Aceitas (Ajustes Mandatórios no Plano)** na íntegra.
   - **Seção 2: Críticas Ignoradas (Descartes Fundamentados)** na íntegra.
2. **Texto curto opcional no chat (máx. 4–6 linhas, sem re-resumir os itens do relatório e SEM pergunta no fim do texto)**: Informe apenas o balanço (`X críticas aceitas | Y críticas ignoradas`) e os links clicáveis (caminhos absolutos) para o relatório, `01-red-team.md`, `02-blue-team.md`, `03-arbitragem.md` e o plano original.
3. **`AskUserQuestion` acoplado nesse mesmo turno**:
   - **Se houver 0 críticas aceitas**: inclua também no mesmo turno `Edit` adicionando `- **Debate Técnico**: Validado sem ajustes pendentes` ao cabeçalho de `<caminho_plano>` e chame `AskUserQuestion` oferecendo `"Executar o plano agora (plan-executor) (Recommended)"` ou `"Manter o plano salvo para executar depois"`.
   - **Se houver críticas aceitas na Seção 1 de `<referee_artifact>`**: chame `AskUserQuestion` incluindo **obrigatoriamente** links clicáveis no enunciado:
     - `question`: `"O debate técnico identificou X ajustes procedentes no plano [<slug>.md](<workspace_path>/<caminho_plano>). Consulte o relatório consolidado em [00-relatorio.md](<workspace_path>/discussao/<slug>/00-relatorio.md) ou em [03-arbitragem.md](<workspace_path>/discussao/<slug>/03-arbitragem.md) (Red: [01-red-team.md](<workspace_path>/discussao/<slug>/01-red-team.md) | Blue: [02-blue-team.md](<workspace_path>/discussao/<slug>/02-blue-team.md)). Como deseja proceder com o plano?"`
     - `options`:
       - `"Aplicar todas as críticas aceitas no plano original (Recommended)"`
       - `"Escolher manualmente quais críticas aceitas aplicar no plano"`
       - `"Manter o plano original sem alterações por enquanto"`

#### 5.2. Escolha Manual (Se Solicitada) e Aplicação Acoplada com Limpeza + Handoff (`Edit` + `Bash` + `AskUserQuestion` no Mesmo Turno)
1. **Segunda Pergunta (apenas se o usuário escolher `"Escolher manualmente quais críticas aceitas aplicar no plano"`)**:
   - Invoque `AskUserQuestion` com `multiSelect: true`:
   - `question`: `"Consulte os detalhes de cada item em [00-relatorio.md](<workspace_path>/discussao/<slug>/00-relatorio.md) ou em [03-arbitragem.md](<workspace_path>/discussao/<slug>/03-arbitragem.md). Selecione quais críticas aceitas pelo Árbitro você deseja incorporar ao plano:"`
   - `options`: **NUNCA passe apenas o título cru**. Cada opção DEVE conter identificador, reversibilidade (`⚠️` se irreversível / `🔄` se reversível), título, operação indicada e arquivo de evidência:
     - Formato: `"[ITEM-XX] [⚠️/🔄] <Título Curto> — [<Tipo de Operação> na <Etapa>] (<arquivo.ext:Lxx>)"`
     - *(Exemplo: `"[ITEM-01] 🔄 Risco de HTML Inválido e Conflito de Eventos — [MODIFICAR ETAPA 2] (LinhaGestao.tsx:L45) (Recommended)"`)*
2. **Aplicação das Mudanças no Plano, Limpeza de `discussao/<slug>/` e Handoff no Mesmo Turno**:
   - Caso o usuário opte por aplicar (todas ou as selecionadas), leia `<caminho_plano>` (se ainda não estiver em contexto) e execute **em um único turno de chamadas de ferramentas** (`Edit` + `TodoWrite` + `AskUserQuestion` — **nunca** faça `Edit` sozinho para perguntar em texto no turno seguinte!):
     1. **`Edit` em `<caminho_plano>`**: Aplique as operações especificadas pelo Árbitro (`MODIFICAR ETAPA X`, `INSERIR NOVA ETAPA ENTRE X E Y` ou `REORDENAR ETAPAS`), sincronizando **Checklist de Execução de Etapas** e **Especificação das Etapas**, preservando a invariante de build e registrando no cabeçalho `- **Debate Técnico**: Validado e revisado`.
     2. **`Bash` (somente se o usuário escolher a opção de limpeza)**: remova `01-red-team.md`, `02-blue-team.md` e `03-arbitragem.md` de `discussao/<slug>/` (e `discussao/` caso fique vazio) — o histórico completo permanece em `00-relatorio.md`; por isso a limpeza é opcional.
     3. **`TodoWrite`**: Marque todos os 4 passos do debate como `completed`.
     4. **`AskUserQuestion`**: No mesmo turno (com resumo curto opcional das edições no `content`, **sem terminar o texto com pergunta aberta**), ofereça o handoff final com link clicável para `[<slug>.md](<workspace_path>/<caminho_plano>)`:
        - `"Executar o plano revisado agora (plan-executor) (Recommended)"`
        - `"Executar o plano revisado agora e limpar os intermediários de discussao/<slug>/ (plan-executor)"`
        - `"Aceitar e manter apenas o plano revisado salvo em plans/ por enquanto"`

## Convenções de Ferramentas do ZCode (obrigatórias)
- **Subagentes**: dispare via `Agent` com `subagent_type: "<nome>"`, `description` curto (3–5 palavras) e `prompt`. Vários `Agent` no mesmo bloco de chamadas rodam em paralelo. Subagentes rodam em segundo plano: após disparar, encerre o turno e aguarde a notificação de conclusão (não faça polling nem invente resultados). Eles encerram sozinhos ao concluir — não existe comando de encerramento.
- **Continuar um subagente** (loop de ajustes / re-revisão de delta): `SendMessage` com `to: "<agentId>"` (o id retornado pelo `Agent`) e `message: "..."`. Não crie um subagente novo para revisar um delta.
- **`AskUserQuestion`**: de 1 a 4 perguntas por chamada, cada uma com 2 a 4 opções `{label, description}` (máximo 4); opção recomendada em primeiro lugar, com o sufixo `(Recommended)` no `label`. Use `multiSelect: true` para seleção múltipla. Invoque-a **no mesmo bloco de chamadas** que conclui a fase (`Write`/`Edit`), nunca em um turno só de texto, e nunca termine o texto com pergunta aberta.
- **Progresso**: use `TodoWrite` (um único item `in_progress` por vez) nas fases do fluxo.
- **Ferramentas de arquivo**: `Read` (com `offset`/`limit` para trechos), `Write` (sobrescreve o arquivo), `Edit` (substituição exata de texto) e `Bash` (comandos; aguarde o resultado em primeiro plano quando dele depender). Links clicáveis: caminhos absolutos em Markdown (`[nome](/caminho/absoluto)`).
