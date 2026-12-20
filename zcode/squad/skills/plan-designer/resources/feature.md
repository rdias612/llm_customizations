# Plano de Desenvolvimento: [Nome da Feature]

- **Data**: AAAA-MM-DD
- **Status**: [ ] Planejado
- **Arquivo de Controle**: `plans/[slug].md`
- **Arquétipo**: `feature`

## 1. Visão Geral e Regras Locais Aplicáveis
- **Objetivo**: [Descrição clara da funcionalidade e valor entregue ao usuário ou sistema]
- **Requisitos e Contratos de API/UI**:
  - [Endpoints, DTOs, componentes ou interfaces introduzidas ou expandidas]
  - [Regras de negócio, validações de payload e comportamentos esperados]
- **Restrições do Projeto (`AGENTS.md`)**:
  - [Regras críticas de arquitetura, padrões de estilo e restrições locais]
- **Comando de Build Global**: `[ex: npm run build / tsc --noEmit / pytest / cargo check]`

## 2. Checklist de Execução de Etapas
- [ ] Etapa 1: Definição de Modelos, Tipos e Contratos
- [ ] Etapa 2: Implementação da Lógica de Negócio / Core Service
- [ ] Etapa 3: Integração de Interface / Endpoints / Adaptadores
- [ ] Etapa 4: Validação Funcional, Casos de Borda e Build Global

---

## 3. Especificação das Etapas

### Etapa 1: Definição de Modelos, Tipos e Contratos
- **Objetivo**: [Estabelecer a fundação estrutural sem quebrar código existente]
- **Arquivos e Símbolos Afetados**:
  - `caminho/arquivo.ext` (`TipoA`, `InterfaceB`)
- **Instruções Técnicas**:
  1. [Criar ou atualizar schemas, tipos e interfaces públicas]
  2. [Garantir tipagem estrita e ausência de tipos permissivos (any/object genérico)]
- **Verificação da Etapa**: `[ex: npx tsc --noEmit / cargo check / mypy .]`
- **Critérios de Aceitação (Code Review)**:
  - Contratos e tipos declarados cobrem todos os campos necessários.
  - Nenhum contrato pré-existente foi corrompido ou quebrado.

### Etapa 2: Implementação da Lógica de Negócio / Core Service
- **Objetivo**: [Implementar a regra de negócio central de forma desacoplada]
- **Arquivos e Símbolos Afetados**:
  - `caminho/service.ext` (`funcaoCore`)
- **Instruções Técnicas**:
  1. [Implementar regras de negócio, transformações e validações]
  2. [Tratar erros explicitamente com mensagens descritivas]
- **Verificação da Etapa**: `[ex: npm test -- tests/unit/service.test.ts / pytest tests/unit/]`
- **Critérios de Aceitação (Code Review)**:
  - Lógica implementada conforme requisitos e livre de efeitos colaterais indesejados.
  - Tratamento explícito de exceções e fluxos de erro.

### Etapa 3: Integração de Interface / Endpoints / Adaptadores
- **Objetivo**: [Conectar a regra de negócio aos pontos de entrada (UI, controllers ou CLI)]
- **Arquivos e Símbolos Afetados**:
  - `caminho/controller.ext` ou `caminho/component.ext`
- **Instruções Técnicas**:
  1. [Conectar os endpoints ou componentes de UI ao serviço core]
  2. [Implementar feedback visual, tratamento de status HTTP ou mensagens de retorno]
- **Verificação da Etapa**: `[ex: npx tsc --noEmit / npm test / build focado]`
- **Critérios de Aceitação (Code Review)**:
  - Integração limpa respeitando a separação de responsabilidades.
  - Entrada e saída validadas contra os contratos estabelecidos na Etapa 1.

### Etapa 4: Validação Funcional, Casos de Borda e Build Global
- **Objetivo**: [Validar a feature de ponta a ponta, cobrir casos de borda e confirmar integridade global]
- **Arquivos e Símbolos Afetados**:
  - `caminho/tests/e2e_ou_integration.ext`
- **Instruções Técnicas**:
  1. [Adicionar validações para casos de borda (dados nulos, payload inválido, concorrência)]
  2. [Executar o comando de validação global do projeto]
- **Verificação da Etapa**: `[Comando de Build Global]`
- **Critérios de Aceitação (Code Review)**:
  - Feature 100% funcional sem quebrar cenários existentes.
  - Build global finalizado com status de sucesso (`exit code 0`).
