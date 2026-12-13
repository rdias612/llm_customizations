# Diretrizes do Squad (`squad`)

## Roteamento de Skills
Ative e leia o `SKILL.md` correspondente (inclusive quando o usuário colar o plano ou código inline no chat):
- **Refinar ideia, explorar opções ou especificar pedido complexo (`sparring`)**: Entrevista o usuário via `ask_question` para fechar buracos no pedido (podendo comparar 3 caminhos no chat ou disparar 3 `divergent-generator` em paralelo para decidir abordagens de implementação/arquitetura em código) e gera `spec/<funcionalidade_resumida>.md` com desejo, escopo e critérios de aceite.
- **Comparar 3 abordagens técnicas divergentes (`divergent-trio`)**: Dispara 3 `divergent-generator` em paralelo para materializar 3 soluções/arquiteturas alternativas no diretório solicitado, com tabela comparativa de trade-offs no chat.
- **Prototipar 3 conceitos visuais, telas, slides ou propostas sem alterar código (`concept-trio`)**: Dispara 3 subagentes em paralelo (`ui-prototyper`, `slide-designer`, `doc-prototyper` ou `concept-generator`) gravando diretamente em `mockups/`, `decks/`, `docs/propostas/` ou `concepts/`, com comparativo exclusivo no chat.
- **Inicializar novo projeto ou módulo (`project-scaffold`)**: Conduz sondagem de stack, gera estrutura limpa baseada em templates arquiteturais (Clean Architecture, Modular Monolith ou Minimal) com tooling essencial e prepara o handoff para o `plan-designer`.
- **Refatoração guiada com preservação de contratos (`guided-refactor`)**: Mapeia superfície pública e consumidores, valida baseline de testes verde, gera plano de refatoração estruturado e faz handoff seguro para o `plan-executor`.
- **Planejar funcionalidade ou mudança (`plan-designer`)**: Consome o pedido (ou `spec/<funcionalidade_resumida>.md`) e gera plano em 3–6 etapas coesas (`plans/<slug>.md`) ou aciona o *Fast-Track* em micro-tarefas ($\le 2$ arquivos).
- **Debater ou estressar plano (`plan-debater`)**: Executa Red Team $\rightarrow$ Blue Team $\rightarrow$ Árbitro em `discussao/<slug>/` com artefato na UI, decisão via `ask_question` e limpeza automática dos intermediários ao aceitar.
- **Executar plano (`plan-executor`)**: Orquestra `code-implementer` e `code-reviewer` etapa por etapa, com *Express Track* + *Floor Guard* ($\le 30$ linhas locais) e commit atômico por etapa.
- **Explorar projeto e propor features (`idea-orchestrator`)**: Diagnóstico, 3 ideadores em paralelo e curadoria com roadmap em `ideation/`.
- **Detectar e limpar code slop tático (`find-code-slop`)**: Auditoria com `code-slop-auditor` (higiene local, falhas silenciosas, *escape hatches*, dead code, *test slop* e comentários óbvios/redundantes) e limpeza delegada ao `code-implementer`.
- **Auditar duplicação e design estrutural (`audit-system-design`)**: Diagnóstico *read-only* com `system-design-auditor` (duplicação de regras/conhecimento, coordenação repetida, contratos frágeis, reinvenção de módulos e coesão, com Teste de Remoção e *co-change*) e handoff para `plan-designer` ou `sparring`.
- **Sincronizar ou auditar documentação (`update-docs`)**: Pipeline `project-explorer` $\rightarrow$ `doc-writer` $\rightarrow$ `doc-reviewer` via `doc_review/`.

## Invariantes Globais
1. **Precedência Local**: Regras técnicas, de arquitetura, segurança e validação do repositório (`AGENTS.md` / `GEMINI.md`) têm prioridade sobre qualquer convenção geral. Pré-checks que exijam MCPs ou leitura de guias locais devem ser feitos pelo orquestrador e repassados no prompt do subagente.
2. **Isolamento do Orquestrador**: Durante a execução de um plano (`plan-executor`), o orquestrador edita apenas o arquivo de plano e conduz commits; toda edição de código passa por `invoke_subagent(TypeName="code-implementer")`. Cláusulas de fallback por ausência de perfis de outros harnesses (ex.: `react-frontend-engineer`) ou restrições a "subagentes de frontend" não dispensam o `code-implementer`.
3. **Limpeza de Subagentes**: Encerre os subagentes (`manage_subagents` com `kill`) ao concluir cada etapa ou fase (ou use `run_workflow` para pipelines/trios paralelos com ciclo de vida automático).
4. **Progresso Visível na UI**: Em fluxos multi-etapas (`plan-executor`, `plan-debater`, `idea-orchestrator`, `update-docs`), mantenha o usuário informado com `update_steps` e `update_focus` ao transitar entre fases/etapas.
