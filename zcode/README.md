# ZCode

Customizações para o ZCode, organizadas em plugins. Cada plugin possui manifesto (`.zcode-plugin/plugin.json`), skills e subagentes próprios.

| Plugin | Versão | Descrição | Documentação |
| --- | --- | --- | --- |
| squad | 1.25.0 | Suíte de subagentes para refinamento de ideias e exploração técnica (sparring/divergent-trio), prototipagem visual/conceitual (concept-trio), scaffolding e refatoração guiada, design e execução de planos, debate adversário, ideação, auditoria de code slop/design e documentação técnica. | [squad/README.md](squad/README.md) |

Estrutura comum de cada plugin: `.zcode-plugin/plugin.json`, `README.md`, `skills/` e `agents/`.

O diretório também funciona como marketplace local: `marketplace.json` lista os plugins disponíveis e aponta para suas pastas.

## Plugins Disponíveis

### [squad](squad/)

Port do plugin `squad` do Antigravity ([antigravity/squad](../antigravity/squad), v1.24.2) para o formato nativo do ZCode: 12 skills e 17 subagentes. O comportamento e o ciclo de vida (sparring → plan-designer → plan-debater → plan-executor, mais ideação, auditorias, documentação e prototipagem) são os mesmos.

- **Manifesto**: `.zcode-plugin/plugin.json`
- **Skills (`skills/`)**: `sparring`, `plan-designer`, `plan-debater`, `plan-executor`, `idea-orchestrator`, `find-code-slop`, `audit-system-design`, `update-docs`, `concept-trio`, `divergent-trio`, `project-scaffold`, `guided-refactor`
- **Subagentes (`agents/`)**: `code-implementer`, `code-reviewer`, `plan-red-team`, `plan-blue-team`, `plan-referee`, `project-explorer`, `feature-ideator`, `feature-evaluator`, `code-slop-auditor`, `system-design-auditor`, `divergent-generator`, `ui-prototyper`, `slide-designer`, `doc-prototyper`, `concept-generator`, `doc-writer`, `doc-reviewer`

As divergências intencionais em relação à versão do Antigravity estão documentadas em [squad/README.md](squad/README.md#diferenças-em-relação-à-versão-gemini). As principais: ferramentas do ZCode no lugar das do Gemini, sem encerramento manual de subagentes, relatórios consolidados em Markdown no lugar dos artefatos de UI, limite de 4 opções por pergunta e invariantes dentro de cada skill (o ZCode não tem componente equivalente a `rules/AGENTS.md`).

## Instalação

O ZCode não carrega plugins direto deste diretório; ele é uma fonte de marketplace. Após clonar o repositório:

1. Em **Plugin Marketplace → Add → Add Plugin Marketplace**, informe o caminho absoluto da pasta `zcode/` deste repositório (a que contém `marketplace.json`, não a pasta do plugin).
2. Em **Personal → llm-customizations-zcode → Squad**, clique em **Install**.
3. Depois de instalado, o plugin é gerenciado em **Settings → Plugins**.

Para atualizar após um `git pull`: no botão de engrenagem da página do marketplace (**Marketplace Sources**), use **Refresh this marketplace** em `llm-customizations-zcode` e depois **Update** na página do plugin.

> O comportamento em runtime ainda não foi validado no harness. O manifesto, o catálogo e a consistência de nomes entre skills, agentes e arquivos foram verificados estaticamente.
