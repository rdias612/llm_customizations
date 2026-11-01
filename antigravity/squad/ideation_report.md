# RelatÃ³rio de DiagnÃ³stico e Proposta de EvoluÃ§Ã£o do Plugin
- **Data**: 2026-10-20
- **Alvo**: `squad` (Plugin de OrquestraÃ§Ã£o de Agentes)
- **Status da Proposta**: Implementada na `v1.7.0` apÃ³s refinamento arquitetural e eliminaÃ§Ã£o de over-engineering (Git Step Committer, End-of-Plan Gatekeeper & PR Summary inline, Rollback CirÃºrgico Simplificado por Whitelist, Triagem Adaptativa no Pre-Flight com soberania do usuÃ¡rio e Re-anchoring Assistido).

---

## SeÃ§Ã£o 1: DiagnÃ³stico TÃ©cnico e de Escopo

### Camada 1 â€” Ficha TÃ©cnica Arquitetural e RestriÃ§Ãµes do AGENTS.md
- **PropÃ³sito**: SuÃ­te enxuta e de alta performance de orquestraÃ§Ã£o de subagentes para o ecossistema Antigravity, cobrindo o ciclo ponta a ponta de engenharia: design de planos atÃ´micos (com triagem adaptativa), execuÃ§Ã£o sequencial isolada com code review, ideaÃ§Ã£o via *Blackboard* e auditoria search-first de code slop.
- **Stack & Tecnologia**: EspecificaÃ§Ãµes declarativas Markdown/YAML ([plugin.json](file:///C:/Users/Rian/.gemini/config/plugins/squad/plugin.json) v1.7.0, `SKILL.md`, `agents/*.md`), regras de orquestraÃ§Ã£o ([rules/AGENTS.md](file:///C:/Users/Rian/.gemini/config/plugins/squad/rules/AGENTS.md)) e ferramentas nativas (`grep_search`, `find_by_name`, `list_dir`, `edit_file`, `git`).
- **MÃ³dulos Principais e Responsabilidades**:
  - `skills/plan-designer`: ConcepÃ§Ã£o de planos atÃ´micos sequenciais (`plans/<slug>.md`) com verificaÃ§Ã£o prÃ©via de contratos no cÃ³digo real, validaÃ§Ã£o polimÃ³rfica por etapa e triagem adaptativa no Pre-Flight para micro-tarefas ($\le 2$ arquivos).
  - `skills/plan-executor` + `code-implementer` + `code-reviewer`: ExecuÃ§Ã£o sequencial por referÃªncia de arquivo; isolamento estrito de duplas por etapa, loop via `send_message`, encerramento com `kill` ao aprovar, Git Step Committer atÃ´mico, Rollback CirÃºrgico por whitelist da etapa, Re-anchoring Assistido e End-of-Plan Gatekeeper.
  - `skills/idea-orchestrator` + `project-explorer` + `feature-ideator` + `feature-evaluator`: Pipeline de exploraÃ§Ã£o, geraÃ§Ã£o ortogonal (3 eixos) e refinamento crÃ­tico em disco (*Blackboard*), poupando >90% de contexto.
  - `skills/find-code-slop` + `code-slop-auditor`: Varredura cirÃºrgica search-first (modo delta ou full) contra dead code, antipadrÃµes e capturas silenciosas.
- **RestriÃ§Ãµes InegociÃ¡veis (`AGENTS.md` e Agentes)**:
  - **Zero PoluiÃ§Ã£o de Contexto**: Subagentes configurados com `inheritCustomizations: false` e `inheritMcp: false`; passagem estrita por referÃªncia de arquivo sem copy-paste de cÃ³digo.
  - **PrecedÃªncia Local**: Diretrizes locais (`AGENTS.md` / `GEMINI.md`) tÃªm prioridade absoluta sobre convenÃ§Ãµes gerais.
  - **AvanÃ§o Condicionado & Commit AtÃ´mico**: Nenhuma etapa avanÃ§a sem `[VEREDITO: APROVADO]` do `code-reviewer`, atualizaÃ§Ã£o imediata do checkbox (`- [x]`) e commit semÃ¢ntico atÃ´mico com tÃ­tulo e descriÃ§Ã£o do que foi feito (em repositÃ³rios Git).
  - **Integridade de I/O e Sem Rebuild Redundante**: EdiÃ§Ã£o estritamente por ferramentas nativas (sem scripts de shell gravando arquivos para evitar corrupÃ§Ã£o de encoding no Windows); revisor inspeciona apenas diff isolado (`git --no-pager diff -- <arquivos>`) sem re-executar builds jÃ¡ aprovados.

### Camada 2 â€” Dores Identificadas e Resolvidas
1. **Falta de Atomicidade no Git**: Resolvida via **Git Step Committer** com tÃ­tulo semÃ¢ntico e descriÃ§Ã£o resumida do que foi feito por etapa.
2. **AusÃªncia de Rollback Seguro**: Resolvida via **Rollback CirÃºrgico Simplificado** baseado exclusivamente na whitelist dos arquivos tocados na etapa atual, sem comandos globais destrutivos nem pastas temporÃ¡rias extras.
3. **Falta de Fechamento de Ciclo (End-of-Plan)**: Resolvida via **End-of-Plan Gatekeeper**, que executa o comando de build global ao final do plano e entrega o resumo de PR pronto diretamente no chat/plano, sem criar arquivos `.pr.md` Ã³rfÃ£os.
4. **Custo Alto para Fixes Pequenos**: Resolvida via **Triagem Adaptativa no Pre-Flight** do `plan-designer`, que identifica micro-tarefas ($\le 2$ arquivos) antes de qualquer ediÃ§Ã£o e oferece o Fast-Track respeitando a soberania do desenvolvedor.
5. **Inflexibilidade em Voo**: Resolvida via **Re-anchoring Assistido**, que pausa e consulta o usuÃ¡rio via `ask_question` caso um impedimento arquitetural real exija reescrever as etapas pendentes (`- [ ]`), preservando as concluÃ­das (`- [x]`).

---

## SeÃ§Ã£o 2: Propostas Consolidadas e Refinadas (Implementadas na v1.7.0)

### 1. Git Step Committer (Commits SemÃ¢nticos AtÃ´micos por Etapa com TÃ­tulo e DescriÃ§Ã£o)
- **Status**: **Implementado**.
- **Objetivo**: Registrar imutavelmente no Git cada etapa validada e aprovada, com tÃ­tulo padronizado e descriÃ§Ã£o concisa do que foi alterado.
- **Funcionamento**: No [skills/plan-executor/SKILL.md](file:///C:/Users/Rian/.gemini/config/plugins/squad/skills/plan-executor/SKILL.md), ao receber `[VEREDITO: APROVADO]` do revisor:
  1. Executa pre-flight check de Git (`git rev-parse --is-inside-work-tree`).
  2. Extrai do relatÃ³rio do `code-implementer` o resumo objetivo do que foi feito (1-3 frases sucintas).
  3. Atualiza o `- [x] Etapa K: [Nome]` no plano markdown.
  4. Executa o commit atÃ´mico contendo tÃ­tulo semÃ¢ntico e descriÃ§Ã£o resumida:
     ```bash
     git add -- "<arquivos_tocados_na_etapa>" "<caminho_do_plano>"
     git commit --no-verify --no-gpg-sign -m "feat(<slug>): [Etapa K] <nome da etapa>" -m "<descricao_breve_e_resumida_do_que_foi_feito>"
     ```

### 2. Rollback CirÃºrgico Simplificado por Whitelist da Etapa
- **Status**: **Implementado (Refinado sem `.agent/quarantine/` nem snapshots por etapa)**.
- **Objetivo**: Restaurar a integridade do repositÃ³rio caso uma etapa esgote as 3 tentativas de ajuste e o usuÃ¡rio opte por reverter, sem afetar etapas anteriores (`1..K-1`) nem tocar em arquivos untracked preexistentes do desenvolvedor.
- **Funcionamento**:
  1. Como as etapas $1 \dots K-1$ jÃ¡ estÃ£o commitadas no `HEAD` e o `code-implementer` reporta a lista exata de arquivos criados/modificados na Etapa $K$, nÃ£o hÃ¡ necessidade de snapshots prÃ©vios ou pastas de quarentena.
  2. Se o usuÃ¡rio escolher reverter a Etapa $K$ no `ask_question`:
     - Reverte exclusivamente os arquivos modificados da etapa (`git checkout HEAD -- "<arquivos_modificados_da_etapa>"`).
     - Trata apenas os arquivos novos listados pelo implementador naquela etapa conforme confirmaÃ§Ã£o do usuÃ¡rio, mantendo 100% intactos quaisquer rascunhos untracked preexistentes.

### 3. End-of-Plan Gatekeeper & Resumo de PR Inline
- **Status**: **Implementado (Refinado sem geraÃ§Ã£o de arquivo `.pr.md` solto)**.
- **Objetivo**: Fechamento formal do ciclo de entrega com validaÃ§Ã£o de build global e sumÃ¡rio de PR pronto para uso sem sujar o working tree apÃ³s o Ãºltimo commit.
- **Funcionamento**: ApÃ³s a conclusÃ£o e commit de todas as etapas pendentes no [skills/plan-executor/SKILL.md](file:///C:/Users/Rian/.gemini/config/plugins/squad/skills/plan-executor/SKILL.md):
  1. O orquestrador executa o **Comando de Build Global** declarado na seÃ§Ã£o 1 do plano.
  2. Se o build global falhar, atualiza o cabeÃ§alho para `- **Status**: [!] Falha no Build Global` e consulta o usuÃ¡rio para abrir uma etapa corretiva de hotfix.
  3. Se aprovado, atualiza o status para `- **Status**: [x] ConcluÃ­do` (incluindo essa atualizaÃ§Ã£o no commit final ou mantendo a Ã¡rvore limpa) e apresenta diretamente no chat o **Resumo de PR** estruturado (tÃ­tulo, sumÃ¡rio executivo das etapas e diff stat), sem criar arquivos `.pr.md` extras no repositÃ³rio.

### 4. Triagem Adaptativa no Pre-Flight & Fast-Track com Soberania do Desenvolvedor
- **Status**: **Implementado (Refinado sem Circuit Breaker em voo)**.
- **Objetivo**: Evitar a burocracia de criar e revisar um arquivo `plans/<slug>.md` completo para micro-tarefas ($\le 2$ arquivos), preservando a soberania do desenvolvedor.
- **Funcionamento**: No Passo 1 (*InspeÃ§Ã£o CirÃºrgica Focada*) do [skills/plan-designer/SKILL.md](file:///C:/Users/Rian/.gemini/config/plugins/squad/skills/plan-designer/SKILL.md):
  1. A decisÃ£o entre **Fast-Track** e **Standard Track** Ã© tomada **100% no Pre-Flight** pelo arquiteto.
  2. **Micro-tarefa ($\le 2$ arquivos existentes, sem novos mÃ³dulos arquiteturais)**:
     - Se o usuÃ¡rio pediu apenas para *planejar*, o arquiteto oferece via `ask_question` executar diretamente via Fast-Track (1 etapa atÃ´mica com `code-implementer` + `code-reviewer` + commit atÃ´mico) ou gerar o arquivo formal `plans/<slug>.md`.
     - Se o usuÃ¡rio jÃ¡ autorizou a execuÃ§Ã£o direta, aciona imediatamente a dupla `code-implementer` + `code-reviewer` e finaliza com o Git Step Committer.
  3. **Demanda padrÃ£o ou complexa ($\ge 3$ arquivos ou mÃºltiplos passos interdependentes)**:
     - Segue o **Standard Track**, gerando `plans/<slug>.md` com checklist sequencial para o `plan-executor`.

### 5. Re-anchoring Assistido (Replanejamento de Etapas Pendentes sob ConfirmaÃ§Ã£o)
- **Status**: **Implementado (Refinado com aprovaÃ§Ã£o obrigatÃ³ria do usuÃ¡rio)**.
- **Objetivo**: Permitir readequaÃ§Ã£o das etapas pendentes (`- [ ]`) caso surja uma incompatibilidade tÃ©cnica real durante a execuÃ§Ã£o, sem permitir que subagentes reescrevam o plano de forma autÃ´noma/silenciosa.
- **Funcionamento**:
  1. Caso o `code-implementer` e o `code-reviewer` identifiquem um impedimento estrutural real que inviabilize a etapa atual ou as etapas seguintes, o `plan-executor` pausa o ciclo e consulta o usuÃ¡rio via `ask_question` apresentando o diagnÃ³stico.
  2. Apenas se o usuÃ¡rio aprovar o replanejamento, o orquestrador atualiza as etapas pendentes (`- [ ]`) no arquivo `plans/<slug>.md` (mantendo todas as etapas `- [x]` jÃ¡ concluÃ­das e commitadas intactas) e retoma a execuÃ§Ã£o.

---

## SeÃ§Ã£o 3: Matriz Consolidada (EsforÃ§o vs. Impacto)

| ID | Funcionalidade | Status | Impacto | MÃ³dulos Afetados | Complexidade Adicionada |
|---|---|---|---|---|---|
| **1** | **Git Step Committer** | ConcluÃ­do | **Alto** | `skills/plan-executor/SKILL.md`, `rules/AGENTS.md` | MÃ­nima |
| **3** | **End-of-Plan Gatekeeper & PR Inline** | ConcluÃ­do | **Muito Alto** | `skills/plan-executor/SKILL.md` | MÃ­nima (sem `.pr.md` extra) |
| **2** | **Rollback CirÃºrgico Simplificado** | ConcluÃ­do | **Alto** | `skills/plan-executor/SKILL.md` | MÃ­nima (via whitelist da etapa) |
| **4** | **Triagem Adaptativa (Pre-Flight Fast-Track)** | ConcluÃ­do | **Muito Alto** | `skills/plan-designer/SKILL.md`, `rules/AGENTS.md` | Baixa (decisÃ£o no Pre-Flight) |
| **5** | **Re-anchoring Assistido** | ConcluÃ­do | **Alto** | `skills/plan-executor/SKILL.md` | Baixa (sob confirmaÃ§Ã£o humana) |

---

## SeÃ§Ã£o 4: Diretrizes InegociÃ¡veis de Engenharia
1. **Regra da NÃ£o-Destrutividade**: Nenhuma automaÃ§Ã£o executa `git clean` global; reversÃµes atuam estritamente sobre a whitelist de arquivos tocados na etapa atual.
2. **Isolamento de Erro do Git**: Comandos Git com falha degradam graciosamente para modo *Checklist-Only* sem abortar o fluxo do desenvolvedor.
3. **Soberania do Desenvolvedor**: DecisÃµes de Fast-Track (quando solicitado planejamento) e replanejamento de etapas pendentes (*Re-anchoring*) passam sempre pela confirmaÃ§Ã£o do usuÃ¡rio.
