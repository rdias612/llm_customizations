---
name: concept-trio
description: >-
  Use esta skill quando o usuário quiser prototipar 3 ideias, conceitos visuais, mockups HTML
  de frontend, apresentações/slides ou propostas conceituais alternativas sem alterar o código
  de produção (diferente de 'sparring'/'divergent-generator', que decide caminhos técnicos de
  implementação). Dispara 3 subagentes em paralelo para persistir os artefatos no diretório
  solicitado e resume o comparativo executivo diretamente no chat com links clicáveis.
---

# Triplo Prototipador Conceitual (`concept-trio`)

Esta skill coordena **3 subagentes concorrentes** para idealizar, prototipar e materializar 3 soluções conceituais ou visuais alternativas para validação humana prévia. O objetivo **não é alterar código de produção do projeto** nem decidir implementação de backend/código (papel do `sparring` com `divergent-generator`), mas sim criar protótipos visuais e conceituais para o usuário avaliar antes de avançar.

A skill realiza **roteamento inteligente de subagentes especializados** para garantir a máxima qualidade em cada use case, além de dispor de um agente generalista para conceitos exploratórios fora dos casos visuais/documentais padrão.

---

## Roteamento Inteligente de Subagentes Especializados

| Use Case / Domínio | Subagente Especializado | Formato de Artefato | Foco Técnico |
| :--- | :--- | :--- | :--- |
| **Frontend / Telas de UI** | `ui-prototyper` (3x) | `.html` autocontido | Tailwind CDN, dados realistas, micro-interações em JS vanilla |
| **Apresentações / Decks / PPTs** | `slide-designer` (3x) | `.html` interativo ou `.md` | Decks navegáveis por setas `←` `→`, narrativa, speaker notes |
| **Propostas de Documentação** | `doc-prototyper` (3x) | `.md` estruturado | Tutorials, referências formais, cookbooks e diagramas Mermaid |
| **Outros Conceitos / Genérico** | `concept-generator` (3x) | `.md`, `.json`, `.yaml`, etc. | Jornadas, fluxos conceituais, payloads, templates, PRDs |

*(Nota: Caso algum subagente específico não esteja disponível no ambiente atual, utilize `subagent_type: "general-purpose"` com os papéis descritos abaixo).*

---

## Princípios de Execução

1. **Materialização Rápida e Independente de Código**:
   - Cada subagente produz um arquivo de artefato completo e autossuficiente diretamente na pasta designada.
   - O projeto de produção existente permanece 100% intocado.
2. **Persistência Direta dos Artefatos**:
   - Os subagentes escrevem seus artefatos diretamente na pasta indicada pelo usuário (ou padrão) usando `Write`.
   - Cada subagente retorna ao orquestrador apenas uma notificação concisa (5 a 8 linhas) com trade-offs e o link do arquivo gerado.
3. **Consolidação Exclusiva no Chat**:
   - O agente principal **não cria nenhum arquivo extra de consolidação em disco**.
   - A síntese comparativa é apresentada inteiramente no chat com links clicáveis (caminho absoluto), tabela de trade-offs estéticos/estruturais e comandos rápidos para abrir/testar.
4. **Execução Concorrente (`Agent` x3)**:
   - Atualize o `TodoWrite` antes de disparar o trio.
   - Dispare os 3 subagentes em paralelo no mesmo bloco de chamadas via `Agent`. Eles rodam em segundo plano e encerram sozinhos ao concluir: aguarde as 3 notificações (não faça polling nem invente resultados).

---

## Fluxo de Execução

### Passo 1: Triagem do Use Case, Diretório e Subagente

1. **Classifique a Demanda**:
   - **Frontend / Telas (`.html`)**: Selecione o subagente `ui-prototyper`.
   - **Slides / Apresentações (`.html` ou `.md`)**: Selecione o subagente `slide-designer`.
   - **Propostas de Documentação (`.md`)**: Selecione o subagente `doc-prototyper` *(para sincronizar docs reais com o código, use `update-docs`)*.
   - **Outros Protótipos Conceituais (Fluxos, Jornadas, Templates, PRDs)**: Selecione o subagente `concept-generator` *(para comparar abordagens de implementação em código/backend, use `sparring` com `divergent-generator`)*.

2. **Defina o Diretório de Destino (`<target_dir>`)**:
   - Se o usuário especificou um caminho (ex.: `mockups/nova-tela/`, `docs/propostas/`, `decks/`), use exatamente esse diretório.
   - Se não especificou, adote um diretório padrão:
     - Frontend: `mockups/<nome-da-tela>/`
     - Slides: `decks/<tema>/`
     - Propostas de Documentação: `docs/propostas/<tema>/`
     - Genérico: `concepts/<tema>/`
   - Garanta que o diretório exista antes de acionar os subagentes.

3. **Configure os 3 Eixos de Divergência**:
   - **Se Frontend (`ui-prototyper`)**:
     - *Opção 1 — Minimalista & Clean*: Layout linear, foco em legibilidade e alto respiro. (`opcao_1_minimalista.html`)
     - *Opção 2 — Dashboard Produtivo & Denso*: Múltiplos painéis, alta densidade, tabelas e métricas. (`opcao_2_dashboard.html`)
     - *Opção 3 — Experiencial & Moderno*: Bento grid, glassmorphism e micro-transições visuais. (`opcao_3_experiencial.html`)
   - **Se Slides (`slide-designer`)**:
     - *Opção 1 — Pitch Executivo / Decisores*: Foco em métricas, ROI e síntese executiva de alto impacto. (`opcao_1_pitch_executivo.html`)
     - *Opção 2 — Deep-Dive Técnico / Arquitetura*: Foco em diagramas conceituais, topologia e robustez. (`opcao_2_tecnica.html`)
     - *Opção 3 — Storytelling & Narrativa de Usuário*: Foco na jornada do usuário e visão "Antes vs. Depois". (`opcao_3_storytelling.html`)
   - **Se Documentação (`doc-prototyper`)**:
     - *Opção 1 — Tutorial Hands-On (Quickstart)*: Focado em velocidade de adoção prática. (`opcao_1_tutorial.md`)
     - *Opção 2 — Referência Formal (Especificação)*: Focado em contratos de API e restrições. (`opcao_2_referencia.md`)
     - *Opção 3 — Cookbook / Casos de Uso*: Focado em receitas práticas e troubleshooting. (`opcao_3_cookbook.md`)
   - **Se Conceito Genérico (`concept-generator`)**:
     - *Opção 1 — Enxuta / Pragmática*: Solução direta com o menor número de componentes.
     - *Opção 2 — Enterprise / Modular*: Altamente desacoplada, configurável e expansível.
     - *Opção 3 — Orientada a Eventos / Reativa*: Baseada em publicação/assinatura ou streaming.

---

### Passo 2: Disparo Concorrente dos 3 Subagentes Especializados

Em uma única rodada de ferramentas, invoque simultaneamente os 3 subagentes selecionados:

#### Subagente 1
- `subagent_type`: `<nome_do_agente_especifico>` (ex: `"ui-prototyper"`, `"slide-designer"`, `"doc-prototyper"` ou `"concept-generator"`)
- `description`: `"Specialist 1 - Minimalista/Direto"`

- `Prompt`:
  > "Você é o especialista responsável pela **Opção 1** para o conceito: `<demanda>`.
  > Escreva a proposta completa e autossuficiente diretamente no arquivo: `<caminho_opcao_1>` usando `Write`.
  > Não envie o código/conteúdo inteiro no chat. Retorne APENAS um resumo de 5 a 8 linhas contendo:
  > - Link clicável: [Opção 1: Nome](<caminho_opcao_1>)
  > - Filosofia de design e proposta central
  > - Principais trade-offs
  > - Perfil ou caso de uso ideal desta opção."

#### Subagente 2
- `subagent_type`: `<nome_do_agente_especifico>`
- `description`: `"Specialist 2 - Estruturado/Denso"`

- `Prompt`:
  > "Você é o especialista responsável pela **Opção 2** para o conceito: `<demanda>`.
  > Escreva a proposta completa e autossuficiente diretamente no arquivo: `<caminho_opcao_2>` usando `Write`.
  > Não envie o código/conteúdo inteiro no chat. Retorne APENAS um resumo de 5 a 8 linhas contendo:
  > - Link clicável: [Opção 2: Nome](<caminho_opcao_2>)
  > - Filosofia de design e proposta central
  > - Principais trade-offs
  > - Perfil ou caso de uso ideal desta opção."

#### Subagente 3
- `subagent_type`: `<nome_do_agente_especifico>`
- `description`: `"Specialist 3 - Inovador/Experiencial"`

- `Prompt`:
  > "Você é o especialista responsável pela **Opção 3** para o conceito: `<demanda>`.
  > Escreva a proposta completa e autossuficiente diretamente no arquivo: `<caminho_opcao_3>` usando `Write`.
  > Não envie o código/conteúdo inteiro no chat. Retorne APENAS um resumo de 5 a 8 linhas contendo:
  > - Link clicável: [Opção 3: Nome](<caminho_opcao_3>)
  > - Filosofia de design e proposta central
  > - Principais trade-offs
  > - Perfil ou caso de uso ideal desta opção."

---

### Passo 3: Apresentação Comparativa e Handoff (`AskUserQuestion` no Mesmo Turno)

Após receber as notificações com os resumos dos 3 subagentes, apresente na mesma resposta (**sem gerar arquivos extras de consolidação em disco e sem terminar o texto com pergunta aberta**) e invoque `AskUserQuestion`:

1. **Apresentação e Links de Acesso Rápido**:
   - `[Opção 1: Nome](<caminho_opcao_1>)` — Descrição em 1 linha.
   - `[Opção 2: Nome](<caminho_opcao_2>)` — Descrição em 1 linha.
   - `[Opção 3: Nome](<caminho_opcao_3>)` — Descrição em 1 linha.

2. **Matriz Comparativa de Decisão**:
   - Exiba a tabela comparando Abordagem, Densidade/Profundidade, Pontos Fortes, Trade-offs e Público Recomendado, seguida de uma recomendação curta.

3. **Decisão Interativa Acoplada (`AskUserQuestion`)**:
   - Na **mesma resposta**, chame `AskUserQuestion` (opção recomendada em primeiro lugar, com `(Recommended)` no label):
     - `"Transformar a Opção X em especificação detalhada (sparring) (Recommended)"`
     - `"Gerar plano técnico direto a partir da Opção X (plan-designer)"`
     - `"Seguir com outra opção (Y ou Z) ou combinar elementos"`
     - `"Apenas manter os 3 protótipos salvos no diretório"`

## Convenções de Ferramentas do ZCode (obrigatórias)
- **Subagentes**: dispare via `Agent` com `subagent_type: "<nome>"`, `description` curto (3–5 palavras) e `prompt`. Vários `Agent` no mesmo bloco de chamadas rodam em paralelo. Subagentes rodam em segundo plano: após disparar, encerre o turno e aguarde a notificação de conclusão (não faça polling nem invente resultados). Eles encerram sozinhos ao concluir — não existe comando de encerramento.
- **Continuar um subagente** (loop de ajustes / re-revisão de delta): `SendMessage` com `to: "<agentId>"` (o id retornado pelo `Agent`) e `message: "..."`. Não crie um subagente novo para revisar um delta.
- **`AskUserQuestion`**: de 1 a 4 perguntas por chamada, cada uma com 2 a 4 opções `{label, description}` (máximo 4); opção recomendada em primeiro lugar, com o sufixo `(Recommended)` no `label`. Use `multiSelect: true` para seleção múltipla. Invoque-a **no mesmo bloco de chamadas** que conclui a fase (`Write`/`Edit`), nunca em um turno só de texto, e nunca termine o texto com pergunta aberta.
- **Progresso**: use `TodoWrite` (um único item `in_progress` por vez) nas fases do fluxo.
- **Ferramentas de arquivo**: `Read` (com `offset`/`limit` para trechos), `Write` (sobrescreve o arquivo), `Edit` (substituição exata de texto) e `Bash` (comandos; aguarde o resultado em primeiro plano quando dele depender). Links clicáveis: caminhos absolutos em Markdown (`[nome](/caminho/absoluto)`).
