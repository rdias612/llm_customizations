---
name: project-scaffold
description: >-
  Use esta skill quando o usuário solicitar inicializar, configurar do zero (scaffolding)
  ou estruturar um novo projeto, serviço ou módulo arquitetural padronizado.
  Conduz a sondagem de stack, gera a árvore de diretórios limpa com tooling essencial
  (lint, testes, tipagem, gitignore) baseada em templates arquiteturais consolidados
  (Clean Architecture, Modular Monolith) e prepara o terreno para o plan-designer.
---

# Project Scaffold (Bootstrap e Scaffolding Arquitetural)

Esta skill conduz a **Fase de Inicialização e Bootstrap Arquitetural**, gerando a estrutura de diretórios, configurações de build/lint/testes e esqueleto de código de forma modular, limpa e determinística, preparando o repositório para o ciclo de desenvolvimento com o `plan-designer`.

```mermaid
flowchart TD
    A["Demanda de Novo Projeto ou Módulo"] --> B["Passo 1: Sondagem de Requisitos & Arquétipo"]
    B -->|"Clean Arch, Modular Monolith ou Minimal"| C["Carregar Template em ./templates/"]
    C --> D["Passo 2: Materialização da Árvore & Tooling Base"]
    D -->|"Write para estrutura, config & stubs"| E["Validação de Compilação & Tipagem Inicial"]
    E --> F["Passo 3: Geração de README.md, AGENTS.md & Handoff"]
    F -->|"Transição Assistida"| G["plan-designer (Primeira Feature)"]
```

---

## Princípios de Operação

1. **Não-Destrutividade e Checagem de Conflitos**:
   - Antes de criar qualquer arquivo, inspecione o diretório alvo via `Bash` (listagem de diretório).
   - Se o diretório já contiver arquivos (cenário *Brownfield* ou diretório não-vazio), nunca sobrescreva arquivos sem confirmação explícita do usuário. Pergunte se deve usar um subdiretório isolado ou mesclar os arquivos com segurança.
2. **Tooling Mínimo Viável (Anti-Slop / KISS)**:
   - Adicione apenas as ferramentas estritamente indispensáveis para garantir qualidade, tipagem estrita e execução de testes:
     - Formatter e Linter rápidos e consolidados (ex.: Biome, ESLint ou Ruff).
     - Test runner enxuto (ex.: Vitest ou Pytest).
     - Tipagem estrita ativada por padrão (`strict: true` no `tsconfig.json`, `mypy`/`pyright` no Python).
     - Arquivo `.gitignore` completo e adequado à stack.
   - Evite adicionar dezenas de dependências cosméticas, pré-processadores desnecessários ou bibliotecas sem demanda explícita.
3. **Materialização Cirúrgica via Ferramentas Nativas**:
   - Todo arquivo deve ser criado usando a ferramenta nativa `Write`.
   - É estritamente vedado o uso de comandos de shell (`echo`, `Set-Content`, `cat <<`) para geração de arquivos, evitando problemas de encoding (UTF-8 sem BOM) e quebras de linha em ambientes Windows.
4. **Handoff Arquitetural Contínuo para o `plan-designer`**:
   - O scaffolding encerra fornecendo a base pronta com `README.md` e regras locais em `AGENTS.md`, contendo o comando de build global oficial.
   - Em seguida, oferece ao usuário o acionamento direto do `plan-designer` para criar o primeiro plano de implementação de regra de negócio.

---

## Fluxo de Execução

### Passo 1: Sondagem de Requisitos e Seleção de Arquétipo

1. **Identificação do Diretório Alvo**:
   - Determine se o scaffolding será feito na raiz do workspace ou em um subdiretório (ex.: `packages/<nome>`, `services/<nome>`, `modules/<nome>`).
   - Inspecione o caminho de destino via `Bash`. Se houver arquivos pré-existentes ou decisões em aberto sobre stack/arquétipo, consulte o usuário via `AskUserQuestion` em uma única rodada (com a 1ª opção `(Recommended)` e sem enviar mensagem prévia só de texto).
2. **Sondagem de Linguagem e Runtime**:
   - Identifique a stack desejada (ex.: TypeScript/Node, Python, Go, Rust) e o gerenciador de pacotes preferido (pnpm, npm, uv, poetry, pip, etc.).
3. **Seleção do Modelo Arquitetural**:
   - Avalie as opções com base no escopo:
     - **Clean Architecture** (`templates/clean-arch.md`): Camadas estritas e isoladas (`domain/`, `usecases/`, `adapters/`, `infrastructure/`). Ideal para domínios corporativos ricos, APIs duradouras e sistemas desacoplados de frameworks.
     - **Modular Monolith** (`templates/modular-monolith.md`): Domínios autônomos organizados em módulos (`modules/<modulo>/` com `api/`, `internal/`, `infra/`), compartilhamento centralizado em `shared/` e composição em `app/`. Ideal para sistemas em rápida evolução com múltiplos domínios de negócio.
     - **Minimal CLI / Library**: Estrutura minimalista com `src/`, `tests/` e ponto de entrada único, priorizando simplicidade máxima.
4. **Seleção de Ferramentas Essenciais**:
   - Defina o linter, o test runner e a configuração de tipagem estrita recomendados para a stack escolhida.

---

### Passo 2: Materialização da Árvore de Diretórios e Esqueleto Inicial

1. **Leitura do Template Arquitetural**:
   - Leia o arquivo de template correspondente ([clean-arch.md](./templates/clean-arch.md) ou [modular-monolith.md](./templates/modular-monolith.md)) usando `Read`.
2. **Criação da Hierarquia e Código Inicial via `Write`**:
   - Crie a estrutura de diretórios e arquivos canônicos descritos no template.
   - Crie stubs funcionais mínimos e desacoplados (ex.: entidade de exemplo, interface de repositório, caso de uso ou handler demonstrativo) para comprovar a viabilidade da arquitetura e das importações.
3. **Configuração de Tooling e Dependências**:
   - Crie o `.gitignore` contendo exclusões padrão da stack (artefatos de build, dependências de terceiros, variáveis de ambiente `.env`, caches de teste e linter).
   - Crie o manifesto de dependências (`package.json`, `pyproject.toml`, etc.) contendo scripts padronizados:
     - `build`: comando de compilação ou empacotamento.
     - `test`: comando de execução de testes.
     - `lint`: comando de checagem estática de código.
     - `typecheck`: checagem estrita de tipos sem emissão de arquivos (`tsc --noEmit`, `mypy`).
   - Crie os arquivos de configuração de tipagem (`tsconfig.json` com `strict: true` e path aliases, ou configurações correspondentes da linguagem).
4. **Validação de Integridade e Compilação**:
   - Execute o comando de checagem rápida de tipagem ou compilação da stack via `Bash` (ex.: `npx tsc --noEmit` ou `python -m py_compile ...`).
   - Certifique-se de que o esqueleto gerado compila perfeitamente com zero erros ou warnings.

---

### Passo 3: Criação de Documentação Inicial e Handoff com `plan-designer`

1. **Criação do `README.md`**:
   - Documente o propósito do projeto, o modelo arquitetural escolhido, a árvore de diretórios explicada e a lista de comandos para instalação, build, testes e linting.
2. **Criação ou Atualização do `AGENTS.md`**:
   - Registre as regras de arquitetura locais, as convenções de imports e o comando oficial de build global a ser respeitado por todos os agentes em sessões futuras.
3. **Handoff Interativo Acoplado (`AskUserQuestion` na Mesma Resposta)**:
   - Na **mesma resposta** que conclui o scaffolding (junto da gravação final de `README.md`/`AGENTS.md` ou imediatamente após o check de compilação retornar verde, **sem encerrar o texto com pergunta aberta** e nunca em turno separado só de texto), apresente o resumo executivo com links clicáveis (caminhos absolutos) e invoque `AskUserQuestion`:
     - `"Planejar a primeira funcionalidade agora (plan-designer) (Recommended)"`
     - `"Refinar requisitos da primeira funcionalidade antes do plano (sparring)"`
     - `"Apenas manter a estrutura gerada por enquanto"`

## Convenções de Ferramentas do ZCode (obrigatórias)
- **Subagentes**: dispare via `Agent` com `subagent_type: "<nome>"`, `description` curto (3–5 palavras) e `prompt`. Vários `Agent` no mesmo bloco de chamadas rodam em paralelo. Subagentes rodam em segundo plano: após disparar, encerre o turno e aguarde a notificação de conclusão (não faça polling nem invente resultados). Eles encerram sozinhos ao concluir — não existe comando de encerramento.
- **Continuar um subagente** (loop de ajustes / re-revisão de delta): `SendMessage` com `to: "<agentId>"` (o id retornado pelo `Agent`) e `message: "..."`. Não crie um subagente novo para revisar um delta.
- **`AskUserQuestion`**: de 1 a 4 perguntas por chamada, cada uma com 2 a 4 opções `{label, description}` (máximo 4); opção recomendada em primeiro lugar, com o sufixo `(Recommended)` no `label`. Use `multiSelect: true` para seleção múltipla. Invoque-a **no mesmo bloco de chamadas** que conclui a fase (`Write`/`Edit`), nunca em um turno só de texto, e nunca termine o texto com pergunta aberta.
- **Progresso**: use `TodoWrite` (um único item `in_progress` por vez) nas fases do fluxo.
- **Ferramentas de arquivo**: `Read` (com `offset`/`limit` para trechos), `Write` (sobrescreve o arquivo), `Edit` (substituição exata de texto) e `Bash` (comandos; aguarde o resultado em primeiro plano quando dele depender). Links clicáveis: caminhos absolutos em Markdown (`[nome](/caminho/absoluto)`).
