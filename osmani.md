# Sugestões de Melhoria para o Plugin `squad` (Referência: `addyosmani/agent-skills`)

Análise comparativa entre o plugin [`antigravity/squad`](antigravity/squad/plugin.json) (v1.16.0) e o repositório de referência `addyosmani/agent-skills`, com foco em **qualidade de execução**, **confiabilidade de ativação** e **portabilidade entre PCs**.

---

## Resumo Executivo

O `squad` já supera o `addyosmani/agent-skills` em **orquestração multiagente com estado**: ciclo completo (`plan-designer` $\rightarrow$ `plan-debater` $\rightarrow$ `plan-executor`), *Blackboard* em disco para economizar contexto, *Express Track* por tamanho de diff, loop via `send_message` e commits atômicos por etapa.

Onde o `addyosmani/agent-skills` traz ganhos claros que valem ser incorporados:
1. **Correções de higiene e compatibilidade já presentes no `squad`** (ferramentas legadas nos agentes, limite de `suggestedPrompts`, drift de versão e artefato residual com caminho pessoal).
2. **Guardrails anti-atalho nas skills** (*Anti-Rationalization*, *Red Flags*, *Floor Guard* no diff).
3. **Otimização de roteamento e contexto** (`description` orientada a gatilho sem resumir workflow, *Strip Reasoning* no debate e `rules/AGENTS.md` minimalista).
4. **Validação leve de portabilidade** para sincronizar e instalar entre máquinas sem surpresas.

---

## 1. Correções Imediatas no `squad` (Quick Wins)

| Item | Situação Atual no Repo | Ação Recomendada | Referência |
| :--- | :--- | :--- | :--- |
| **Nomes de tools nos agentes** | 3 agentes (`plan-red-team`, `plan-blue-team`, `plan-referee`) usam `read_file`/`write_file`; os outros 9 ainda declaram tools legadas (`view_file`, `write_to_file`, `replace_file_content`, `multi_replace_file_content`, `grep_search`, `find_by_name`, `list_dir`) | Padronizar o frontmatter `tools:` para os nomes atuais do Antigravity e evitar citar nomes internos de tools no corpo das skills (princípio *Write the Procedure, Not the Workaround* de `docs/skill-anatomy.md`) | [agents/](antigravity/squad/agents) e [plan-designer/SKILL.md](antigravity/squad/skills/plan-designer/SKILL.md) |
| **`suggestedPrompts` em `plugin.json`** | Possui **5** prompts; a especificação de plugins do Antigravity aceita no máximo **3** (os extras são ignorados) | Reduzir para os **3** prompts principais e adicionar metadados opcionais (`author`, `repository`, `license`) | [antigravity/squad/plugin.json](antigravity/squad/plugin.json) |
| **Artefato residual com caminho de usuário** | Existe um relatório antigo com encoding corrompido (`RelatÃ³rio`) e caminhos absolutos locais (`~/.gemini/config/...` com usuário hardcoded) dentro da pasta distribuível do plugin | Remover o arquivo da pasta do plugin (ou movê-lo para fora da árvore instalável), atendendo também ao [AGENTS.md](AGENTS.md) de portabilidade | [antigravity/squad/ideation_report.md](antigravity/squad/ideation_report.md) |
| **Drift de versão** | `plugin.json` está em `1.16.0`, mas o catálogo do harness ainda lista `1.13.0` | Atualizar a tabela de versão para `1.16.0` | [antigravity/README.MD](antigravity/README.MD) |
| **Links `file:///` incompletos** | Em `update-docs`, os links estão como `file:///doc_review/...` sem o prefixo do workspace | Alinhar ao padrão `file:///<workspace_path>/doc_review/...` usado em `plan-debater` e `idea-orchestrator` | [update-docs/SKILL.md](antigravity/squad/skills/update-docs/SKILL.md) |

---

## 2. Melhorias de Engenharia para Importar de `addyosmani/agent-skills`

### 2.1. Tabelas de *Common Rationalizations* e *Red Flags* nas Skills
- **Referência no Osmani**: `docs/skill-anatomy.md` (seções *Common Rationalizations*, *Red Flags* e *Verification*).
- **Por que vale implementar**: LLMs frequentemente racionalizam atalhos para "ir mais rápido" e acabam violando o contrato da skill.
- **Onde aplicar primeiro**:
  - [plan-designer/SKILL.md](antigravity/squad/skills/plan-designer/SKILL.md):
    - *"Já sei onde fica o símbolo, não preciso ler o arquivo"* $\rightarrow$ Risco de `#Linicio-Lfim` alucinado e retrabalho no implementador.
    - *"É uma feature média, vou criar 10 etapas pequenas"* $\rightarrow$ Viola a meta de 3–6 etapas coesas.
  - [plan-executor/SKILL.md](antigravity/squad/skills/plan-executor/SKILL.md):
    - *"São só 20 linhas, vou editar direto sem `code-implementer`"* $\rightarrow$ Polui o contexto do orquestrador e quebra o isolamento por etapa.
    - *"Vou rodar `npm run build` dentro do `code-implementer` só para ter certeza"* $\rightarrow$ Desperdiça tempo/turnos duplicando o papel do `code-reviewer` e do Gatekeeper final.
    - *"Vou juntar os commits das etapas no final"* $\rightarrow$ Impede o rollback cirúrgico por etapa.

### 2.2. *Floor Guard* Automático no Express Track e no `code-reviewer`
- **Referência no Osmani**: `skills/constraint-driven-development/SKILL.md` e `skills/constraint-driven-development/references/floor-guard.md`.
- **Por que vale implementar**: No `squad`, etapas $\le 30$ linhas passam pelo **Express Track** (sem `code-reviewer`), e etapas maiores vão para o [code-reviewer.md](antigravity/squad/agents/code-reviewer.md). Hoje o `code-slop-auditor` pega supressões e *test slop* apenas quando invocado manualmente via `find-code-slop`.
- **O que adicionar**: Uma checagem objetiva de 5 linhas no `git diff` (tanto no passo do **Express Track** do `plan-executor` quanto nos critérios do `code-reviewer`) bloqueando aprovação se a etapa introduzir:
  1. Novas supressões de linter/compilador (`@ts-ignore`, `@ts-nocheck`, `eslint-disable`, `# type: ignore`, `# noqa`).
  2. Stubs não implementados ou `catch {}` / `except: pass` vazios.
  3. Testes enfraquecidos (`.skip`, `.todo`, `xit`, remoção de `expect`/`assert` ou deleção de arquivo de teste sem justificativa no plano).
  4. Segredos literais no diff.
  5. Afrouxamento silencioso de regras em `AGENTS.md` / `GEMINI.md` para fazer a etapa passar.

### 2.3. Descrições Focadas em Gatilho (Sem Resumir o Workflow) + Casos *Inline*
- **Referência no Osmani**: `docs/skill-anatomy.md` (*Frontmatter Rules*) e os achados reais de roteamento documentados em `evals/README.md`.
- **Por que vale implementar**:
  - Quando a `description` do YAML lista as etapas do processo, o modelo pode seguir o resumo direto do prompt de sistema em vez de ler o `SKILL.md` completo.
  - Quando o usuário cola um plano ou trecho de código diretamente no chat (*inline*), o modelo tende a responder de imediato sem acionar a skill, a menos que a `description` cubra esse cenário explicitamente.
- **Onde ajustar**:
  - [plan-debater/SKILL.md](antigravity/squad/skills/plan-debater/SKILL.md), [update-docs/SKILL.md](antigravity/squad/skills/update-docs/SKILL.md) e [idea-orchestrator/SKILL.md](antigravity/squad/skills/idea-orchestrator/SKILL.md) hoje detalham nomes de subagentes e pastas (`discussao/`, `doc_review/`, `ideation/`) na `description`.
  - Trocar por descrições enxutas focadas em **intenção + gatilhos** (ex.: *"Use mesmo quando o usuário colar o plano ou diff diretamente no chat"*).

### 2.4. Revisão Adversarial com *Strip Reasoning* e Opção *Cross-Model*
- **Referência no Osmani**: `skills/doubt-driven-development/SKILL.md` (ciclo `CLAIM → EXTRACT → DOUBT → RECONCILE`).
- **Por que vale implementar**:
  - Passar a justificativa/narrativa do autor para o revisor induz viés de concordância.
  - Um revisor rodando no mesmo modelo compartilha pontos cegos com quem escreveu o plano/código.
- **Adaptação enxuta para o `squad`**:
  - No [plan-debater/SKILL.md](antigravity/squad/skills/plan-debater/SKILL.md), orientar que a revisão crítica foque em **Especificação das Etapas + Contratos afetados no código**, tratando motivações em prosa do plano como não verificadas até checar o código real.
  - Em etapas classificadas como **Nível 3** ou debates críticos, permitir opcionalmente passar um `Model` distinto no `invoke_subagent` (já suportado nativamente pelo Antigravity) para o `plan-red-team` ou `code-reviewer`.

### 2.5. Triagem Rápida de Requisitos Antes do `plan-designer` (Inspirado em `interview-me`)
- **Referência no Osmani**: `skills/interview-me/SKILL.md`.
- **Por que vale implementar**: O `plan-designer` faz inspeção de código (Pre-Flight), mas pressupõe que o pedido do usuário já está claro. Se o pedido vier vago (*"adicione autenticação"*, *"melhore a performance"*), o plano nasce em cima de suposições erradas.
- **Adaptação KISS (sem criar nova skill)**: Adicionar uma regra opcional no Passo 1 do [plan-designer/SKILL.md](antigravity/squad/skills/plan-designer/SKILL.md): se faltarem objetivo claro, escopo ou critério de sucesso após ler o código, fazer 1–3 perguntas objetivas com `ask_question` (já trazendo uma opção `(Recommended)` como palpite fundamentado) antes de escrever `plans/<slug>.md`.

### 2.6. Enxugar `rules/AGENTS.md` por *Progressive Disclosure*
- **Referência no Osmani**: `docs/skill-anatomy.md` (*Context Efficiency*) e `docs/antigravity-setup.md`.
- **Por que vale implementar**: O arquivo [rules/AGENTS.md](antigravity/squad/rules/AGENTS.md) é injetado em **toda conversa** com o plugin ativo. Hoje ele já é curto (11 linhas), mas repete parâmetros operacionais (`WaitMsBeforeAsync: 10000`, `git checkout HEAD -- <arquivos>`, lista completa de arquivos de `ideation/`, `ArtifactMetadata`) que já existem dentro de cada `SKILL.md`.
- **Ação recomendada**: Manter em `rules/AGENTS.md` apenas **mapa de roteamento (qual skill usar para cada pedido)** + **invariantes globais** (precedência do `AGENTS.md` local, proibição de editar fora do fluxo quando o plano estiver ativo).

---

## 3. Melhorias para Portabilidade Entre PCs (`llm_customizations`)

Como o objetivo do repositório é transportar customizações entre máquinas diferentes:

1. **Checklist / Script único de verificação pré-sync (inspirado em `scripts/validate-skills.js` e `scripts/validate-versions.js`)**:
   - Sem adicionar frameworks ou dependências externas (respeitando KISS/YAGNI do [AGENTS.md](AGENTS.md)), vale manter um script simples (Node ou PowerShell/Python) ou checklist executado antes de fazer push/pull entre PCs que valide:
     - `plugin.json` válido e com `suggestedPrompts.length <= 3`.
     - Versão igual entre `antigravity/squad/plugin.json`, `antigravity/README.MD` e `antigravity/squad/README.md`.
     - Frontmatter válido (`name` == nome da pasta, `description` presente) em `skills/*/SKILL.md` e `agents/*.md`.
     - Nenhuma ferramenta legada em `agents/*.md` e nenhum caminho absoluto pessoal (`C:\Users\...` / `/Users/...` / `/home/...`) nos arquivos versionados.
2. **Guia curto de instalação/atualização entre PCs no `antigravity/README.MD`**:
   - Inspirado em `docs/antigravity-setup.md` do repositório do Addy, documentar os comandos exatos para instalar ou atualizar a partir do clone local em qualquer PC novo (ex.: `agy plugin install ./antigravity/squad` ou criação de symlink para `~/.gemini/config/plugins/squad`, conforme o sistema operacional).

---

## 4. O que **não** copiar do `addyosmani/agent-skills`

Para manter o `squad` enxuto e fiel ao propósito deste repositório:
- **Não** importar o catálogo de 25 skills genéricas de SDLC (frontend, observability, deprecation, etc.) — o valor do `squad` é ser uma suíte enxuta de orquestração, e o Antigravity já traz skills nativas e plugins específicos para esses domínios.
- **Não** importar os adaptadores multi-plataforma (`.claude-plugin`, `.gemini/commands/*.toml`, `.codex-plugin` dentro do mesmo pacote) no diretório `antigravity/squad/` — o seu repositório já separa os harnesses por pasta na raiz (`antigravity/`, `codex/`, `copilot/`).
- **Não** importar os 13 scripts de `evals/` + fixtures de CI se você não pretende manter uma suíte de testes de LLM para uso pessoal; um único validador estrutural leve resolve 90% dos problemas de portabilidade.

---

## Ordem Sugerida de Implementação

1. **Higiene & Bugfixes (15 min)**: Corrigir `tools:` nos 9 agentes, reduzir `suggestedPrompts` para 3 em `plugin.json`, remover `antigravity/squad/ideation_report.md`, sincronizar versão em `antigravity/README.MD` e corrigir links em `update-docs/SKILL.md`.
2. **Qualidade de Execução (30 min)**: Adicionar *Floor Guard* no Express Track / `code-reviewer` e tabelas curtas de *Anti-Rationalization* + *Red Flags* no `plan-designer` e `plan-executor`.
3. **Roteamento & Portabilidade (30 min)**: Refinar `description` das skills (sem vazar steps + cobrir inputs inline), enxugar `rules/AGENTS.md` e documentar o comando de setup entre PCs no `antigravity/README.MD`.
