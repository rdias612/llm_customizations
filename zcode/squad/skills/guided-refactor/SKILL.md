---
name: guided-refactor
description: >-
  Use esta skill quando o usuário solicitar planejar, estruturar ou conduzir
  refatorações de médio e grande porte, modernização de código legado ou desacoplamento
  arquitetural com garantia estrita de preservação de contratos públicos, invariante de
  compilação entre etapas e prevenção absoluta de quebras de regressão (Blast Radius Zero).
---

# Guided Refactor (Refatoração Guiada por Mapeamento de Contratos)

Esta skill conduz a **Refatoração Cirúrgica e Segura de Código**, garantindo que modificações estruturais, modernizações e desacoplamentos preservem integralmente o comportamento observável, as interfaces públicas e os contratos de APIs/tipos existentes antes de qualquer alteração de código.

```mermaid
flowchart TD
    A["Demanda de Refatoração / Modernização"] --> B["Passo 1: Mapeamento de Superfície & Contratos"]
    B -->|"Bash & Read para assinaturas e consumidores"| C["Passo 2: Baseline de Testes de Regressão"]
    C -->|"Execução da suíte atual; garantir estado verde"| D["Passo 3: Elaboração do Plano via resources/refactor.md"]
    D -->|"Divisão em etapas atômicas com verificação estrita"| E["plans/<slug>.md gerado em disco"]
    E --> F["Passo 4: Handoff para plan-executor & Monitoramento"]
    F -->|"code-implementer + code-reviewer por etapa"| G["Refatoração Concluída com Blast Radius Zero"]
```

---

## Princípios de Operação

1. **Preservação Inegociável de Contratos Públicos**:
   - Assinaturas de métodos e funções exportadas, estruturas de payload, tipos públicos, códigos de erro e rotas HTTP não podem sofrer quebras não intencionais.
   - Qualquer modificação de contrato público deve ser tratada como breaking change explícita e requer aprovação prévia do usuário.
2. **Blast Radius Zero (Raio de Impacto Controlado)**:
   - Mudanças estruturais internas devem permanecer isoladas de seus consumidores até que a nova estrutura esteja estável e testada.
   - Utilize a técnica de migração paralela (*Expand and Contract* ou *Branch by Abstraction*) quando apropriado: introduza a nova estrutura, migre os consumidores gradualmente e remova o legado apenas no final.
3. **Baseline Obrigatório Pré-Refatoração**:
   - Nunca inicie alterações de código sobre uma base que já apresente falhas em testes ou erros de tipagem. O baseline funcional e estático deve estar comprovadamente verde antes da primeira edição.
   - Se a área alvo não possuir testes suficientes, crie testes de caracterização (*characterization tests*) cobrindo o comportamento atual antes de refatorar.
4. **Invariante de Compilação e Build por Etapa**:
   - Ao final de cada etapa atômica, o projeto deve compilar sem erros (`tsc --noEmit`, linters ou compilador nativo) e todos os testes da baseline devem continuar passando.
5. **Anti-Slop e Escopo Estrito (KISS/YAGNI)**:
   - Refatore exclusivamente o que foi delimitado no objetivo. Não realize reescritas oportunistas, não adicione abstrações genéricas prematuras e não introduza bibliotecas externas não solicitadas.

---

## Fluxo de Execução

### Passo 1: Mapeamento de Superfície e Contratos Públicos

1. **Identificação dos Módulos e Símbolos-Alvo**:
   - Localize os arquivos, classes, tipos e funções que serão objeto da refatoração usando `Bash` (busca de arquivos/símbolos no shell) e `Read`.
2. **Mapeamento de Consumidores (Call Graph)**:
   - Execute uma busca via `Bash` (`rg`/`git grep`/`Select-String`) para rastrear todas as referências, importações e pontos de invocação dos símbolos-alvo em todo o repositório.
   - Identifique quais módulos dependem diretamente da API atual e se existem integrações externas (APIs HTTP, eventos, bibliotecas consumidoras).
3. **Catalogação Exata da Superfície Pública**:
   - Registre a lista formal de contratos:
     - Nomes de funções e métodos exportados.
     - Parâmetros obrigatórios, opcionais e seus tipos exatos.
     - Formato e tipo dos valores de retorno ou Promises.
     - Tratamento e lançamento de exceções/erros esperados.
     - Side effects (I/O, cache, mutações de estado) intrínsecos ao contrato.

---

### Passo 2: Geração de Baseline de Testes de Regressão

1. **Execução da Suíte Existente**:
   - Execute a suíte de testes unitários e de integração relevante via `Bash`.
   - Confirme que todos os testes existentes passam (`PASSED`). Caso haja testes falhando antes de iniciar, interrompa e reporte o estado ao usuário.
2. **Avaliação da Cobertura de Caracterização**:
   - Verifique se os cenários críticos e caminhos de exceção da superfície pública mapeada no Passo 1 estão cobertos por asserções válidas.
   - Se houver lacunas evidentes de cobertura, estruture a primeira etapa do plano para adicionar testes de caracterização que congelem o comportamento atual antes de qualquer alteração estrutural.
3. **Validação Estática Baseline**:
   - Execute a checagem rápida de tipos ou linting do projeto (ex.: `tsc --noEmit`, `mypy`, `ruff check`) para registrar o ponto de partida estático.

---

### Passo 3: Elaboração do Plano de Refatoração ([refactor.md](./resources/refactor.md))

1. **Carregamento do Template de Refatoração**:
   - Leia o template oficial em [resources/refactor.md](./resources/refactor.md) com `Read`.
2. **Geração do Arquivo de Plano**:
   - Crie o plano em `plans/<slug>.md` via `Write`, preenchendo todas as seções obrigatórias:
     - **Seção 1 (Visão Geral e Mapeamento de Contratos)**:
       - Objetivo explícito da refatoração.
       - Tabela ou lista da superfície pública e contratos a preservar.
       - Baseline de testes e comandos de validação global.
       - Restrições locais do `AGENTS.md`.
     - **Seção 2 (Checklist de Etapas)**:
       - Etapa 1: Mapeamento de Contratos e Baseline de Regressão.
       - Etapa 2: Refatoração Estrutural Isolada (Camada Interna / Novos Módulos).
       - Etapa 3: Migração Cirúrgica dos Consumidores.
       - Etapa 4: Remoção de Código Legado / Shims e Validação de Não-Regressão.
     - **Seção 3 (Especificação Detalhada por Etapa)**:
       - Para cada etapa, defina o objetivo cirúrgico, arquivos afetados com caminhos exatos, instruções técnicas passo a passo, comando de verificação específico e critérios de aceitação para o code review.
3. **Garantia de Independência Sequencial**:
   - Certifique-se de que a ordem das etapas não interrompa a compilação do projeto em momento algum.

---

### Passo 4: Entrega Acoplada do Plano, Handoff (`Write` + `AskUserQuestion`) e Monitoramento

1. **Apresentação e Escolha de Próximo Passo no Mesmo Turno (`Write` + `AskUserQuestion`)**:
   - Invoque `Write` (`plans/<slug>.md`, Passo 3.2) e `AskUserQuestion` **juntos no mesmo turno de chamadas de ferramentas** (nunca grave o plano sozinho para enviar texto isolado no turno seguinte).
   - No `question` do `AskUserQuestion` (e em um resumo enxuto na mesma resposta, **sem terminar o texto com pergunta aberta**), inclua o link clicável (caminho absoluto) para `plans/<slug>.md`, destaque os contratos públicos mapeados e o comando de verificação da baseline, oferecendo:
     - `"Submeter o plano de refatoração ao debate técnico antes de executar (plan-debater) (Recommended)"` *(coloque `plan-executor` como 1ª opção `(Recommended)` se a refatoração for contida em ≤ 3 etapas com baseline 100% coberta)*
     - `"Executar o plano de refatoração agora (plan-executor)"`
     - `"Ajustar etapas ou contratos mapeados no plano"`
     - `"Apenas manter o plano salvo em plans/ por enquanto"`
2. **Acionamento da Execução**:
   - Conforme a escolha do usuário, leia o `SKILL.md` correspondente e inicie imediatamente `plan-debater` ou `plan-executor` (ou aplique ajustes com `Edit` + `AskUserQuestion` acoplados no mesmo turno).
   - O `plan-executor` coordenará o subagente `code-implementer` para escrita de código e o `code-reviewer` para auditoria independente etapa por etapa.
3. **Monitoramento e Rollback Seguro**:
   - Se qualquer etapa violar contratos existentes, quebrar a compilação ou falhar nos testes da baseline, o revisor deve emitir `[VEREDITO: NECESSITA AJUSTES]` com a causa raiz imediata.
   - Em caso de necessidade de aborto da etapa, aplique rollback cirúrgico restrito aos arquivos daquela etapa (`git checkout HEAD -- <arquivos>`), mantendo o workspace íntegro.

## Convenções de Ferramentas do ZCode (obrigatórias)
- **Subagentes**: dispare via `Agent` com `subagent_type: "<nome>"`, `description` curto (3–5 palavras) e `prompt`. Vários `Agent` no mesmo bloco de chamadas rodam em paralelo. Subagentes rodam em segundo plano: após disparar, encerre o turno e aguarde a notificação de conclusão (não faça polling nem invente resultados). Eles encerram sozinhos ao concluir — não existe comando de encerramento.
- **Continuar um subagente** (loop de ajustes / re-revisão de delta): `SendMessage` com `to: "<agentId>"` (o id retornado pelo `Agent`) e `message: "..."`. Não crie um subagente novo para revisar um delta.
- **`AskUserQuestion`**: de 1 a 4 perguntas por chamada, cada uma com 2 a 4 opções `{label, description}` (máximo 4); opção recomendada em primeiro lugar, com o sufixo `(Recommended)` no `label`. Use `multiSelect: true` para seleção múltipla. Invoque-a **no mesmo bloco de chamadas** que conclui a fase (`Write`/`Edit`), nunca em um turno só de texto, e nunca termine o texto com pergunta aberta.
- **Progresso**: use `TodoWrite` (um único item `in_progress` por vez) nas fases do fluxo.
- **Ferramentas de arquivo**: `Read` (com `offset`/`limit` para trechos), `Write` (sobrescreve o arquivo), `Edit` (substituição exata de texto) e `Bash` (comandos; aguarde o resultado em primeiro plano quando dele depender). Links clicáveis: caminhos absolutos em Markdown (`[nome](/caminho/absoluto)`).
