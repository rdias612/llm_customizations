# Antigravity

Customizações para o Antigravity, organizadas em plugins. Cada plugin tem manifesto, regras, subagentes, skills e assets próprios.

| Plugin | Versão | Descrição | Documentação |
| --- | --- | --- | --- |
| squad | 1.24.0 | Suíte de subagentes para refinamento de ideias e exploração técnica (sparring/divergent-trio), prototipagem visual/conceitual (concept-trio), scaffolding e refatoração guiada, design e execução de planos, debate adversário, ideação, auditoria de code slop/design e documentação técnica. | [squad/README.md](squad/README.md) |

Estrutura comum de cada plugin: `plugin.json`, `README.md`, `rules/AGENTS.md`, `agents/`, `skills/` e `assets/`.

## Instalação e Sincronização entre PCs

O Antigravity descobre plugins globais em `~/.gemini/config/plugins/<nome>/` ou por registro em `~/.gemini/config/plugins.json`. Escolha uma das opções abaixo ao configurar um novo PC:

### Opção 1: Registro via `plugins.json` (Recomendado — sincroniza via `git pull`)
Adicione a pasta `antigravity` deste repositório em `~/.gemini/config/plugins.json` (o Antigravity escaneia 1 nível abaixo de cada `path`):

```json
{
  "entries": [
    { "path": "~/caminho/para/llm_customizations/antigravity" }
  ]
}
```

### Opção 2: Link simbólico ou cópia em `~/.gemini/config/plugins/`
- **Windows (PowerShell)**:
  ```powershell
  New-Item -ItemType Directory -Force "$HOME\.gemini\config\plugins" | Out-Null
  # Junction (não requer privilégio de administrador; atualiza automaticamente com git pull):
  New-Item -ItemType Junction -Path "$HOME\.gemini\config\plugins\squad" -Target (Resolve-Path ".\antigravity\squad")
  # Ou cópia direta:
  Copy-Item -Recurse -Force ".\antigravity\squad" "$HOME\.gemini\config\plugins\squad"
  ```
- **Linux / macOS**:
  ```bash
  mkdir -p ~/.gemini/config/plugins
  ln -sfn "$(pwd)/antigravity/squad" ~/.gemini/config/plugins/squad
  ```

### Exportar plugins pessoais locais para este repositório (Windows)
Para espelhar os plugins pessoais de `~/.gemini/config/plugins/` para `antigravity/` (ignorando automaticamente plugins de marketplace listados com `installedFrom` ou `installProvenance` em `~/.gemini/config/config.json` e terceiros conhecidos) e, opcionalmente, commitar e enviar ao remote:

```powershell
# Pré-visualização (sem gravar alterações)
powershell -NoProfile -ExecutionPolicy Bypass -File .\sync-antigravity.ps1 -DryRun

# Espelhamento completo + prompt interativo de commit e push
powershell -NoProfile -ExecutionPolicy Bypass -File .\sync-antigravity.ps1
```
