---
name: sparring
description: >-
  Use esta skill quando o usuário quiser debater, amadurecer ou refinar uma ideia
  ainda pouco definida para uma funcionalidade nova, tela nova ou mudança complexa
  (ou quando estiver em dúvida entre abordagens técnicas e quiser comparar 3 opções),
  fazendo perguntas para encontrar buracos no pedido e gerando 'spec/<funcionalidade_resumida>.md'
  pronta para o 'plan-designer'.
---

# Sparring (Refinador de Ideias, Exploração de Opções e Especificação)

Esta skill atua como um parceiro de entrevista técnica e de produto para transformar uma ideia ainda crua ou pouco refinada em uma especificação clara, sem buracos, gravada em `spec/<funcionalidade_resumida>.md` e pronta para ser consumida pelo `plan-designer`.

Quando o usuário estiver em dúvida sobre qual caminho seguir em uma decisão, o `sparring` oferece dois níveis de apoio: **Comparação Rápida no Chat (Nível 1)** para decisões conceituais/fluxo ou **Exploração Profunda em Trio (Nível 2)** disparando 3 subagentes `divergent-generator` em paralelo para materializar 3 soluções técnicas concretas antes de bater o martelo.

---

## Princípios de Operação
1. **Zero Alteração em Código de Produção**: O foco exclusivo é entender o desejo real do usuário, destravar dúvidas de abordagem, encontrar lacunas no pedido e consolidar `spec/<funcionalidade_resumida>.md`.
2. **Contexto Antes de Perguntar (*Technical Brief*)**: Antes de fazer perguntas, inspecione rapidamente o repositório (`AGENTS.md`, rotas, telas ou módulos relacionados) para entender como as partes relevantes funcionam hoje e nunca perguntar o que o código já responde.
3. **Perguntas com Consequência Prática (*Socratic Consequence*)**: Evite perguntas genéricas de formulário. Ancore cada pergunta em um caso concreto do projeto ou numa consequência real (ex.: *"Hoje X funciona assim; se fizermos Y, acontece Z — como prefere tratar?"*), dizendo brevemente o que a resposta muda no que será construído.
4. **Entrevista Enxuta e Guiada (`AskUserQuestion`)**: Pergunte apenas o que muda o resultado final. Conduza rodadas curtas (2 a 4 perguntas por vez) via `AskUserQuestion`, oferecendo uma opção inicial `(Recommended)` baseada no padrão do projeto e, em decisões de abordagem/arquitetura onde o usuário possa ter dúvida, inclua uma opção para explorar alternativas (*"Não tenho certeza — me mostre 3 opções antes de eu decidir"*).
5. **Transparência entre Decisão do Usuário vs. Sugestão do Agente**: Nunca misture o que o usuário decidiu com padrões que você assumiu sozinho. Um *default* que o usuário não viu é um *default* que ele não pôde rejeitar.
6. **Parada Obrigatória Antes do Plano**: Nunca gere o plano técnico (`plans/<slug>.md`) nem escreva código no mesmo turno em que criar a spec sem a aprovação explícita do usuário.

---

## Fluxo de Execução

### Passo 1: Leitura Rápida de Contexto (Silenciosa)
1. Leia `AGENTS.md` / `CLAUDE.md` (se existirem) e localize rapidamente arquivos, telas, componentes ou modelos de dados relacionados à ideia do usuário.
2. Identifique como o fluxo relacionado funciona hoje, o que a mudança tocaria e se há alguma restrição, conflito ou caminho mais simples no código que o usuário talvez não tenha considerado.

### Passo 2: Caça a Buracos e Entrevista (`AskUserQuestion`)
Analise a ideia procurando buracos reais conforme a natureza do pedido:
- **Se for uma Tela / Interface nova**:
  - Quais informações, campos e ações precisam existir na tela e qual o objetivo principal do usuário ao abri-la?
  - De onde vêm os dados e o que acontece ao submeter/clicar em cada ação?
  - Como a tela se comporta vazia (*empty state*), carregando (*loading*) ou em caso de erro?
  - Como o usuário chega até ela (menu, botão, rota) e quem tem acesso?
- **Se for uma Funcionalidade / Fluxo ou Mudança Complexa**:
  - Qual é o fluxo principal do início ao fim (gatilho $\rightarrow$ processamento $\rightarrow$ resultado)?
  - O que deve acontecer nos casos de borda, concorrência, dados inválidos, falha ou limite?
  - Como isso interage com dados ou fluxos que já existem no sistema?
  - O que **não** deve entrar nessa entrega (*Fora de Escopo*) e o que faria a entrega ser ruim mesmo funcionando tecnicamente (*Anti-Goals*)?

Conduza a entrevista em **um único turno atômico** (nunca envie o resumo/análise em uma resposta de texto isolada sem chamadas de ferramentas, pois isso encerra o turno sem abrir o modal):
1. Na **mesma resposta** em que invocar `AskUserQuestion`, inclua um texto enxuto (3–8 linhas, sem terminar o texto com perguntas abertas como *"responda abaixo"* ou *"como prefere?"*) resumindo o que entendeu do pedido e qualquer descoberta ou crítica relevante do código atual.
2. Nessa mesma resposta, chame `AskUserQuestion` com **2 a 4 perguntas diretas e específicas ao projeto**, colocando na primeira alternativa de cada pergunta a recomendação mais aderente ao projeto com o sufixo `(Recommended)` no label.
3. Em perguntas sobre arquitetura, estrutura ou fluxo onde o usuário possa não saber qual caminho escolher, adicione a alternativa: `"Não tenho certeza — compare 3 opções para me ajudar a decidir"`.
4. Se as respostas revelarem uma nova bifurcação importante, faça mais uma rodada curta de `AskUserQuestion` até que o desejo esteja fechado e sem ambiguidades.

---

### Passo 2.5 (Sob Demanda): Destravando Dúvidas com 3 Opções (Nível 1 no Chat vs. Nível 2 Trio em Disco)

Sempre que o usuário escolher *"Não tenho certeza — compare 3 opções..."* ou pedir sugestões/exemplos para decidir entre caminhos:

#### Nível 1 — Comparação Rápida no Chat (Dúvidas de Produto, Fluxo ou Escopo)
Se a dúvida for de comportamento, UX ou decisão arquitetural rápida que não exige ver código extenso:
1. Em **uma única resposta**, apresente a **matriz enxuta com 3 abordagens contrastantes** (Pontos Fortes, Trade-offs e Recomendação Opinativa, sem encerrar o texto com pergunta aberta) e invoque **no mesmo turno** `AskUserQuestion` para coletar a escolha (incluindo, quando fizer sentido técnico, uma 4ª opção `"Gerar 3 exemplos concretos em código/arquitetura antes de decidir (Nível 2)"`), seguindo depois para o Passo 3.

#### Nível 2 — Exploração Técnica em Trio (`divergent-generator` x3 em `spec/opcoes_<slug>/`)
Se a dúvida for técnica/estrutural e o usuário quiser ver **3 soluções/exemplos concretos em código ou arquitetura** para decidir:
1. Usando o contexto já levantado no Passo 1 como *Technical Brief* (para que os subagentes não precisem re-explorar o repositório), dispare simultaneamente **3 instâncias de `divergent-generator`** via `Agent`, gravando em `spec/opcoes_<slug>/` sob **3 restrições de engenharia competitivas**:
   - **Opção 1 — Direta & In-Place (KISS / Zero Camadas Extras)**: menor superfície possível (1–2 funções/arquivos), direto no ponto de uso (`spec/opcoes_<slug>/opcao_1_direta.<ext>`).
   - **Opção 2 — Módulo Profundo (*Deep Module* / Interface Mínima)**: complexidade isolada atrás de uma interface pública minúscula (1–3 pontos de entrada) e fácil de testar (`spec/opcoes_<slug>/opcao_2_deep_module.<ext>`).
   - **Opção 3 — Declarativa / Orientada a Dados (Tabela / Pipeline)**: troca `if/else` imperativos por tabela de decisão, máquina de estados ou composição declarativa (`spec/opcoes_<slug>/opcao_3_declarativa.<ext>`).
2. Assim que os 3 subagentes responderem, chame **no mesmo turno** `AskUserQuestion`, acompanhado no texto da resposta pelos links clicáveis (caminhos absolutos) para os 3 arquivos, tabela comparativa de trade-offs e **Recomendação Opinativa** (incluindo eventual **Opção Híbrida**, sem encerrar o texto com pergunta aberta):
   - `"Escolher a Opção X [ou Híbrida] para compor a spec (Recommended)"`
   - `"Escolher a Opção Y para compor a spec"`
   - `"Escolher a Opção Z para compor a spec"`
4. **Fusão e Limpeza Automática**: Assim que o usuário escolher a opção vencedora, extraia o contrato/decisão técnica dela para incorporar na `spec/<funcionalidade_resumida>.md` (Passo 3) e **delete imediatamente o diretório temporário `spec/opcoes_<slug>/`** via `Bash` para não deixar arquivos órfãos no repositório.

---

### Passo 3: Teste do "Arquiteto Cego" (*Builder Check* Mental) e Geração da Spec
1. **Checklist do Arquiteto Cego**: Antes de gravar o arquivo, releia o que foi definido perguntando a si mesmo: *"Se o `plan-designer` ler apenas este arquivo sem o histórico do chat, há algum ponto onde ele teria que adivinhar e um palpite errado mudaria o que será entregue?"*
   - Se a dúvida for menor/técnica, decida você mesmo e liste em **Padrões Assumidos pelo Agente**.
   - Se a dúvida mudar o produto/comportamento para o usuário, pergunte antes de fechar.
2. Crie o arquivo `spec/<funcionalidade_resumida>.md` (usando `Write`, onde `<funcionalidade_resumida>` é um slug curto em kebab-case) seguindo esta estrutura:

```markdown
# Spec: [Título da Funcionalidade ou Tela]

- **Data**: AAAA-MM-DD
- **Status**: Refinada (Pronta para `plan-designer`)
- **Arquivo**: `spec/[funcionalidade_resumida].md`

## 1. O Desejo (Objetivo e Porquê)
[Descrição clara e direta do que deve ser construído, para quem e qual resultado esperado]

## 2. Comportamento Esperado e Decisões Fechadas
- **Decisões do Usuário (Fluxo Principal / Estrutura / Abordagem Escolhida)**:
  - [Decisão explícita 1]
  - [Decisão explícita 2]
- **Regras de Negócio e Casos de Borda (Erros, Estados Vazios, Limites)**:
  - [Comportamento esperado em cada caso levantado]
- **Padrões Assumidos pelo Agente (Revise se discordar)**:
  - [Decisão técnica/padrão preenchido pelo agente com base no projeto + motivo curto]
- **Pontos de Conexão no Projeto**:
  - [Rotas, telas, componentes, tabelas ou módulos existentes com os quais se conecta]

## 3. Rascunho Visual / Fluxo (Quando for Tela ou Fluxo Visual)
```text
[Se envolver tela/layout novo, inclua um rascunho ASCII curto de 6–12 linhas mostrando a disposição dos elementos/ações; caso seja puramente backend, resuma o fluxo ou assinatura do contrato escolhido em 3–8 linhas]
``

## 4. Fora de Escopo e Restrições (Anti-Goals)
- **Fora de Escopo (O que NÃO fazer nesta entrega)**:
  - [Item explicitamente excluído]
- **Anti-Goals (O que evitar para não degradar a experiência/sistema)**:
  - [Ex.: não exigir mais cliques no fluxo atual, não quebrar compatibilidade com X]

## 5. Critérios de Aceite
- [ ] [Critério simples, claro e verificável 1]
- [ ] [Critério simples, claro e verificável 2]
- [ ] [Critério simples, claro e verificável 3]
``

### Passo 4: Entrega Acoplada, Criação Opcional de Issue e Handoff (`AskUserQuestion` no Mesmo Turno)
> **Regra Inegociável de Acoplamento**: Chame `Write` (Passo 3.2) e `AskUserQuestion` (abaixo) **no mesmo turno de chamadas de ferramentas**. **Nunca** grave `spec/<funcionalidade_resumida>.md` sozinho para enviar o resumo em texto no turno seguinte (isso encerra o turno sem abrir a pergunta ao usuário).

1. **No mesmo turno do `Write`** da spec, invoque `AskUserQuestion` incluindo no `question` (e/ou em um texto curto na mesma resposta, **sem terminar o texto com pergunta aberta**) o link clicável `[spec/<funcionalidade_resumida>.md](<workspace_path>/spec/<funcionalidade_resumida>.md)` e 2–3 bullets com os **Padrões Assumidos pelo Agente**, oferecendo:
   - `Aprovar spec e gerar o plano técnico agora (plan-designer) (Recommended)`
   - `Aprovar e manter apenas a spec salva em spec/ por enquanto`
   - `Ajustar pontos ou padrões assumidos na spec`
   - `Criar issue no repositório a partir da spec (completa ou versão resumida)`
2. **Se o usuário escolher criar uma issue no repositório** (se não tiver indicado, pergunte em um `AskUserQuestion` rápido se prefere a **descrição completa** ou a **versão resumida**):
   - Identifique o repositório alvo (`git remote -v`) e **priorize a CLI `gh issue create` via `Bash`**, que cria a issue de forma não-interativa e retorna a URL imediatamente (se `gh` não estiver disponível/autenticado, reporte o bloqueio claramente em vez de simular a criação).
   - **Com a descrição completa da spec (como está)**: utilize um título claro da funcionalidade e passe o arquivo `spec/<funcionalidade_resumida>.md` (`--body-file`).
   - **Com versão resumida orientada ao usuário**: redija uma versão concisa voltada ao ponto de vista do usuário/produto (objetivo e valor entregue, comportamento esperado na experiência, fluxo principal de uso, limites/fora de escopo relevantes ao usuário e critérios de aceite observáveis), **omitindo detalhes técnicos de implementação** ("bit técnico", nomes internos de módulos, tabelas, endpoints, assinaturas ou padrões técnicos assumidos).
   - Assim que `gh issue create` retornar a URL, informe o número/link da issue e invoque **`AskUserQuestion` nessa mesma resposta** (sem pergunta aberta no texto e sem turno intermediário só de texto):
     - `Aprovar spec e gerar o plano técnico agora (plan-designer) (Recommended)`
     - `Aprovar e manter apenas a spec salva em spec/ por enquanto`
     - `Ajustar pontos ou padrões assumidos na spec`
3. **Se o usuário pedir ajustes**, chame **`Edit` (`spec/<funcionalidade_resumida>.md`) e `AskUserQuestion` (item 1) juntos no mesmo turno de chamadas de ferramentas**. **Se o usuário escolher gerar o plano técnico**, leia `SKILL.md` do `plan-designer` e acione imediatamente seu fluxo consumindo a spec aprovada.

## Convenções de Ferramentas do ZCode (obrigatórias)
- **Subagentes**: dispare via `Agent` com `subagent_type: "<nome>"`, `description` curto (3–5 palavras) e `prompt`. Vários `Agent` no mesmo bloco de chamadas rodam em paralelo. Subagentes rodam em segundo plano: após disparar, encerre o turno e aguarde a notificação de conclusão (não faça polling nem invente resultados). Eles encerram sozinhos ao concluir — não existe comando de encerramento.
- **Continuar um subagente** (loop de ajustes / re-revisão de delta): `SendMessage` com `to: "<agentId>"` (o id retornado pelo `Agent`) e `message: "..."`. Não crie um subagente novo para revisar um delta.
- **`AskUserQuestion`**: de 1 a 4 perguntas por chamada, cada uma com 2 a 4 opções `{label, description}` (máximo 4); opção recomendada em primeiro lugar, com o sufixo `(Recommended)` no `label`. Use `multiSelect: true` para seleção múltipla. Invoque-a **no mesmo bloco de chamadas** que conclui a fase (`Write`/`Edit`), nunca em um turno só de texto, e nunca termine o texto com pergunta aberta.
- **Progresso**: use `TodoWrite` (um único item `in_progress` por vez) nas fases do fluxo.
- **Ferramentas de arquivo**: `Read` (com `offset`/`limit` para trechos), `Write` (sobrescreve o arquivo), `Edit` (substituição exata de texto) e `Bash` (comandos; aguarde o resultado em primeiro plano quando dele depender). Links clicáveis: caminhos absolutos em Markdown (`[nome](/caminho/absoluto)`).
