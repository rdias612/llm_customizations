---
name: plan-designer
description: >-
  Use esta skill quando o usuário pedir para planejar, projetar ou estruturar
  um plano técnico de desenvolvimento com checklist de etapas (em 'plans/' ou na raiz),
  a partir de um pedido direto, de um arquivo em 'spec/' (gerado pelo 'sparring')
  ou de requisitos colados no chat.
---

# Plan Designer (Arquiteto e Criador de Planos)

Esta skill conduz a **Fase de Concepção e Planejamento Arquitetural**, gerando um plano técnico determinístico em disco pronto para ser executado pelo `plan-executor`.

## Princípios de Operação
1. **Zero Alteração Direta em Código de Produção**: O arquiteto nunca edita código de produção diretamente; gera o arquivo markdown do plano (`plans/<slug>.md`) ou, em micro-tarefas elegíveis após confirmação do usuário, delega via *Fast-Track* para a dupla `code-implementer` + `code-reviewer`.
2. **Pre-Flight com Mapeamento de Linhas Exatas (Anti-Alucinação e Zero Re-Busca)**: Antes de especificar qualquer etapa, localize os arquivos-alvo, leia os trechos relevantes para confirmar nomes reais de funções/tipos/rotas e anote o **intervalo de linhas exato (`caminho/arquivo.ext#Linicio-Lfim`)** de cada símbolo afetado para que o `code-implementer` abra o trecho direto sem precisar rodar buscas extras.
3. **Etapas Coesas e Invariante de Build (Meta: 3 a 6 Etapas por Plano)**: Agrupe alterações no mesmo arquivo ou no mesmo fluxo vertical (ex.: tipo + função + consumidor direto) em uma única etapa coesa, evitando pulverizar o plano em micro-etapas. Só divida em uma nova etapa quando a mudança ultrapassar ~300 linhas estimadas ou quando a etapa $N+1$ exigir um contrato base consolidado na etapa $N$, mantendo o projeto compilável ao final de cada etapa.
4. **Verificação Adaptativa por Etapa (Guiada pelo `code-reviewer`)**: Indique em cada etapa o nível de verificação esperado conforme o tamanho e risco da mudança (`Nível 1: Inspeção estática de diff` para $\le 30$ linhas locais; `Nível 2: Lint/Teste focal nos arquivos da etapa` para $31\text{–}150$ linhas locais; `Nível 3: Check global de tipos/build` para $> 150$ linhas ou alteração de contratos compartilhados/configs), deixando a decisão final para o `code-reviewer` ao medir o `git diff` real e evitando builds globais lentos em toda etapa.
5. **Aderência Estrita às Regras Locais**: Incorpore no plano as restrições do `AGENTS.md` (ou `GEMINI.md`) do repositório.

---

## Fluxo de Execução

### Passo 1: Inspeção Cirúrgica Focada e Triagem Adaptativa (Pre-Flight)
1. **Consumo de Spec (`spec/<funcionalidade_resumida>.md`) e Detecção de Issue**: Se o pedido referenciar ou vier de uma spec em `spec/`, leia esse arquivo primeiro e adote seu **Desejo**, **Decisões Fechadas**, **Fora de Escopo** e **Critérios de Aceite** como fonte da verdade (sem repetir perguntas já respondidas na spec). Identifique também se há uma ou mais issues do repositório vinculadas (no prompt do usuário, ex.: `#42`, `issue 42`, URL `.../issues/42`, na `spec/` ou no nome da branch Git atual) para registrar no cabeçalho do plano e no commit de Fast-Track (nunca invente um número se não houver evidência clara).
2. Leia o `AGENTS.md` (se existir) e identifique rapidamente os arquivos diretamente relacionados à demanda.
3. Mapeie os símbolos exatos (componentes, funções, tipos, tabelas) e seus respectivos **intervalos de linhas (`#Linicio-Lfim`)** que serão criados ou modificados, lendo apenas as linhas necessárias de cada arquivo.
4. **Gate de Ambiguidade (Alinhamento Pré-Plano)**:
   - Tudo o que for fato verificável no repositório (assinaturas, rotas, dependências, convenções) você investiga sozinho no Pre-Flight — nunca pergunte ao usuário o que o código já responde.
   - Se não houver uma `spec/` prévia e, após inspecionar o código, restarem decisões reais de produto, escopo ou contrato em aberto, faça **1 a 3 perguntas objetivas** via `ask_question` (sempre com a primeira opção marcada como `(Recommended)` com seu palpite fundamentado) antes de gravar o plano.
5. **Triagem Adaptativa de Escopo (100% decidida no Pre-Flight)**:
   - **Standard Track ($\ge 3$ arquivos afetados, novos módulos ou múltiplos passos interdependentes)**: Prossiga direto para o **Passo 2** e gere o arquivo formal `plans/<slug>.md` agrupado em **3 a 6 etapas coesas**.
   - **Fast-Track Elegível ($\le 2$ arquivos existentes, alteração localizada e sem novos módulos)**:
     - Se o usuário pediu apenas para *planejar*, consulte-o brevemente com `ask_question` oferecendo: **(Recomendado) Executar via Fast-Track agora** (sem gerar arquivo `plans/<slug>.md`, delegando direto para `code-implementer` + validação/revisão + commit atômico) ou **Gerar arquivo formal `plans/<slug>.md`**.
     - Se o usuário escolher o Fast-Track (ou se já tiver pedido implementação direta no prompt), invoque `invoke_subagent` com `TypeName: "code-implementer"` em etapa única (não edite código diretamente no agente principal), valide a alteração (via Express Track se $\le 30$ linhas locais ou `code-reviewer`), execute o commit semântico atômico em comando único (`git add -- <arquivos> ; git commit --no-verify --no-gpg-sign -m "feat(<slug>): <titulo>" -m "<resumo>"`, acrescentando `-m "Refs #<N>"` quando houver issue vinculada, com `WaitMsBeforeAsync: 10000`), encerre os subagentes com `kill` e apresente o resumo final.

### Passo 2: Geração do Arquivo de Plano
1. **Caminho de Destino**:
   - Padrão: `plans/<slug_da_tarefa>.md` (ou salve na raiz como `plano_<slug>.md` se o projeto restringir novos diretórios).
2. **Estrutura do Arquivo**:

```markdown
# Plano de Desenvolvimento: [Título da Demanda]

- **Data**: AAAA-MM-DD
- **Status**: [ ] Planejado
- **Arquivo de Controle**: `plans/[slug].md`
- **Issue**: `#<N>` _(incluir apenas quando a demanda tratar de issue do repositório; use `#<N>`, `#<N1>, #<N2>` ou `owner/repo#<N>` para o `plan-executor` vincular os commits no GitHub)_

## 1. Visão Geral e Regras Locais Aplicáveis
- **Objetivo**: [Resumo direto da solução]
- **Restrições do Projeto (`AGENTS.md`)**: [Regras técnicas, SQL, segurança e validação que o implementador e o revisor devem obedecer — não copie cláusulas legadas de roteamento para o agente principal]
- **Comando de Build Global**: `[ex: npm run build / tsc --noEmit / cargo check]`

## 2. Checklist de Execução de Etapas
- [ ] Etapa 1: [Nome da Etapa 1]
- [ ] Etapa 2: [Nome da Etapa 2]

---

## 3. Especificação das Etapas

### Etapa 1: [Nome da Etapa 1]
- **Objetivo**: [O que deve ser entregue nesta etapa coesa]
- **Arquivos, Linhas e Símbolos Afetados**:
  - `caminho/arquivo.ext#L40-L72` (`funcaoX`, `TipoY`)
- **Instruções Técnicas**:
  - [Passos objetivos de implementação]
- **Verificação Sugerida (Avaliada no Diff)**: `[ex: Nível 1 (Express Track <= 30 linhas) / Nível 2 (npx eslint caminho/arquivo.ext) / Nível 3 (npx tsc --noEmit)]`
- **Critérios de Aceitação (Code Review)**:
  - [Critério verificável 1]
  - [Critério verificável 2]
```

### Passo 3: Entrega Acoplada e Próximo Passo Interativo (`write_file` + `ask_question` no Mesmo Turno)
> **Regra Inegociável de Acoplamento**: Invoque `write_file` (Passo 2) e `ask_question` (abaixo) **juntos no mesmo turno de `tool_calls`**. **Nunca** grave `plans/<slug>.md` sozinho para apresentar o resumo em um turno de texto separado (responder só com texto encerra o turno sem abrir o `ask_question`).

1. **No mesmo turno do `write_file`** (ou do `edit_file`, quando o usuário solicitar ajustes no plano), chame obrigatoriamente `ask_question` incluindo no `question` o link clicável `[plans/<slug>.md](file:///<workspace_path>/plans/<slug>.md)` (e, se incluir resumo enxuto das etapas/arquivos/níveis no texto da mesma resposta, **nunca termine o texto com pergunta aberta** como *"Como prefere seguir?"*):
   - **Se o plano for complexo ou de maior risco** ($\ge 4$ etapas, alguma etapa Nível 3, mudança de schema/migration, contrato compartilhado ou múltiplos módulos): coloque `"(Recommended) Submeter ao debate Red Team vs. Blue Team antes de executar (plan-debater)"` como 1ª opção.
   - **Se o plano for direto e contido** (2–3 etapas Nível 1/2 e escopo fechado): coloque `"(Recommended) Executar o plano agora (plan-executor)"` como 1ª opção.
   - Opções a oferecer:
     - `"Submeter ao debate Red Team vs. Blue Team antes de executar (plan-debater)"`
     - `"Executar o plano agora (plan-executor)"`
     - `"Ajustar etapas ou escopo deste plano"`
     - `"Apenas manter o plano salvo em plans/ por enquanto"`
2. Aja imediatamente conforme a resposta do usuário (leia o `SKILL.md` correspondente e inicie `plan-debater` ou `plan-executor`, aplique ajustes com `edit_file` + `ask_question` acoplados no mesmo turno, ou encerre mantendo o arquivo salvo).
