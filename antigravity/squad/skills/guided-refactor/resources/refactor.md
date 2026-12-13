# Plano de Desenvolvimento: [Nome da Refatoração]

- **Data**: AAAA-MM-DD
- **Status**: [ ] Planejado
- **Arquivo de Controle**: `plans/[slug].md`
- **Arquétipo**: `refactor`

## 1. Visão Geral e Mapeamento de Contratos
- **Objetivo**: [Descrever a motivação da refatoração: desacoplamento, simplificação, performance ou manutenibilidade]
- **Superfície Pública e Contratos a Preservar**:
  - [Lista explícita de funções, interfaces, rotas e tipos que NÃO podem quebrar]
  - [Consumidores externos e internos mapeados com seus contratos atuais]
- **Invariante de Compilação e Baseline**:
  - [Comportamento baseline testado e aprovado antes de iniciar alterações]
- **Restrições do Projeto (`AGENTS.md`)**:
  - Refatoração estritamente conservativa: preservação inegociável de contratos públicos.
  - Zero alteração de comportamento de negócio não solicitada (*Blast Radius Zero*).
- **Comando de Build / Testes de Regressão Global**: `[ex: npm test && npm run build / pytest / cargo test]`

## 2. Checklist de Execução de Etapas
- [ ] Etapa 1: Mapeamento de Contratos e Baseline de Regressão
- [ ] Etapa 2: Refatoração Estrutural Isolada (Camada Interna)
- [ ] Etapa 3: Migração Cirúrgica dos Consumidores
- [ ] Etapa 4: Remoção de Código Legado / Slop e Validação de Não-Regressão

---

## 3. Especificação das Etapas

### Etapa 1: Mapeamento de Contratos e Baseline de Regressão
- **Objetivo**: [Garantir que os testes de regressão existentes cobrem a superfície afetada antes de qualquer mudança]
- **Arquivos e Símbolos Afetados**:
  - `tests/regression/test_x.ext`
- **Instruções Técnicas**:
  1. [Executar a suíte existente para confirmar estado verde (baseline)]
  2. [Adicionar asserções de contratos públicos caso haja lacunas de cobertura antes da refatoração]
- **Verificação da Etapa**: `[Comando de testes de regressão direcionado]`
- **Critérios de Aceitação (Code Review)**:
  - Baseline validada e documentada com zero falhas.
  - Contratos públicos catalogados com assinatura e tipos exatos.

### Etapa 2: Refatoração Estrutural Isolada (Camada Interna)
- **Objetivo**: [Reescrever ou extrair módulos internos mantendo adapters ou aliases de compatibilidade]
- **Arquivos e Símbolos Afetados**:
  - `caminho/novo_ou_refatorado.ext` (`simboloInterno`)
- **Instruções Técnicas**:
  1. [Criar a nova estrutura ou simplificar a implementação interna]
  2. [Manter camada de compatibilidade temporária se necessário para evitar quebras em cascata]
- **Verificação da Etapa**: `[ex: npx tsc --noEmit / pytest tests/unit/]`
- **Critérios de Aceitação (Code Review)**:
  - Nova implementação limpa, coesa e aderente aos princípios de design do projeto.
  - Nenhuma quebra de assinatura pública exportada.

### Etapa 3: Migração Cirúrgica dos Consumidores
- **Objetivo**: [Atualizar chamadas internas e consumidores para a nova estrutura de forma incremental]
- **Arquivos e Símbolos Afetados**:
  - `caminho/consumidor1.ext`, `caminho/consumidor2.ext`
- **Instruções Técnicas**:
  1. [Atualizar imports e chamadas em lotes atômicos e ordenados]
  2. [Verificar a compilação a cada lote para garantir o invariante de build]
- **Verificação da Etapa**: `[ex: npx tsc --noEmit && npm test]`
- **Critérios de Aceitação (Code Review)**:
  - Todos os consumidores migrados sem alterações funcionais colaterais.
  - Zero referências a símbolos obsoletos ou caminhos quebrados.

### Etapa 4: Remoção de Código Legado / Slop e Validação de Não-Regressão
- **Objetivo**: [Eliminar código morto, shims temporários e verificar ausência completa de regressões]
- **Arquivos e Símbolos Afetados**:
  - `caminho/antigo_legado.ext` (remoção / limpeza)
- **Instruções Técnicas**:
  1. [Remover código morto, variáveis não utilizadas e aliases obsoletos]
  2. [Executar a suíte de testes de regressão completa e o build global]
- **Verificação da Etapa**: `[Comando de Build / Testes de Regressão Global]`
- **Critérios de Aceitação (Code Review)**:
  - Código limpo, sem resíduos ("slop") ou comentários desatualizados.
  - Suíte completa de testes aprovada com idêntico ou melhor desempenho.
