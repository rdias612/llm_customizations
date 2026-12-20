# llm_customizations

Repositório de customizações (instruções, agentes, skills e plugins) para diferentes harnesses de agentes de código.

## Harnesses

| Diretório | Harness | Estado |
| --- | --- | --- |
| [antigravity/README.MD](antigravity/README.MD) | Antigravity | Com conteúdo: plugin `squad` |
| [copilot/README.md](copilot/README.md) | GitHub Copilot | Sem customizações ainda |
| [codex/README.md](codex/README.md) | Codex | Com conteúdo: plugin `agent-orchestrator` |
| [zcode/README.md](zcode/README.md) | ZCode | Com conteúdo: plugin `squad` (port do Antigravity) |

## Scripts de Manutenção

- `sync-antigravity.ps1`: Script Windows PowerShell para espelhar plugins pessoais locais do Antigravity para `antigravity/` (ignorando terceiros/marketplace e removendo plugins obsoletos no repositório).
  - **Requisitos**: Windows PowerShell, `robocopy`, `git` (`gh` opcional para troca de conta e `push` interativo).
  - **Flags**: `-DryRun` (simulação sem gravar alterações) e `-Exclude <string[]>` (lista de plugins a ignorar).
  - **Detalhes e exemplos**: [antigravity/README.MD](antigravity/README.MD#exportar-plugins-pessoais-locais-para-este-reposit%C3%B3rio-windows).
