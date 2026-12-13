# Plano de Desenvolvimento: [Correção de Defeito / Bugfix]

- **Data**: AAAA-MM-DD
- **Status**: [ ] Planejado
- **Arquivo de Controle**: `plans/[slug].md`
- **Arquétipo**: `bugfix`

## 1. Diagnóstico e Análise de Causa-Raiz
- **Descrição do Defeito**: [Comportamento observado versus comportamento esperado]
- **Caso de Reprodução Mínimo**:
  - [Passos exatos, inputs, payloads ou comandos para disparar a falha]
- **Causa-Raiz Identificada**:
  - [Explicação técnica do mecanismo de falha com referências a arquivo:linha]
- **Restrições do Projeto (`AGENTS.md`)**:
  - Correção estritamente cirúrgica: resolver a causa-raiz sem alterar comportamentos não relacionados.
  - Toda correção deve ser acompanhada de teste de regressão reprodutor.
- **Comando de Build / Validação**: `[ex: npm test / pytest tests/ / cargo test]`

## 2. Checklist de Execução de Etapas
- [ ] Etapa 1: Teste de Reprodução e Falha Inicial (Red)
- [ ] Etapa 2: Correção Cirúrgica da Causa-Raiz (Green)
- [ ] Etapa 3: Blindagem de Casos de Borda e Validação de Não-Regressão

---

## 3. Especificação das Etapas

### Etapa 1: Teste de Reprodução e Falha Inicial (Red)
- **Objetivo**: [Isolar o defeito em um teste automatizado ou script de validação que falha confiavelmente]
- **Arquivos e Símbolos Afetados**:
  - `tests/bugfixes/test_[issue].ext`
- **Instruções Técnicas**:
  1. [Escrever caso de teste minimalista que reproduz o bug observado]
  2. [Executar o teste e certificar-se de que ele falha exatamente pelo motivo diagnosticado na Causa-Raiz]
- **Verificação da Etapa**: `[ex: npm test -- tests/bugfixes/test_[issue].ts (deve falhar)]`
- **Critérios de Aceitação (Code Review)**:
  - O teste reproduz deterministicamente a falha reportada sem depender de estado externo volátil.
  - O teste falha com a mensagem ou erro esperado.

### Etapa 2: Correção Cirúrgica da Causa-Raiz (Green)
- **Objetivo**: [Aplicar a alteração mínima necessária para fazer o teste passar sem efeitos colaterais]
- **Arquivos e Símbolos Afetados**:
  - `caminho/arquivo_com_bug.ext` (`funcaoAfetada`)
- **Instruções Técnicas**:
  1. [Corrigir a condição de guarda, lógica ou tratamento de erro identificado]
  2. [Executar o teste de reprodução e certificar-se de que ele agora passa com sucesso]
- **Verificação da Etapa**: `[ex: npm test -- tests/bugfixes/test_[issue].ts (deve passar)]`
- **Critérios de Aceitação (Code Review)**:
  - Causa-raiz neutralizada com alteração de código concisa e pontual.
  - Teste de reprodução passa com sucesso (`exit code 0`).

### Etapa 3: Blindagem de Casos de Borda e Validação de Não-Regressão
- **Objetivo**: [Cobrir variações do bug (inputs nulos, limites de intervalo) e garantir que nenhuma outra área quebrou]
- **Arquivos e Símbolos Afetados**:
  - `tests/bugfixes/test_[issue].ext`
- **Instruções Técnicas**:
  1. [Adicionar asserções para variações de entrada e cenários de borda adjacentes]
  2. [Executar a suíte de testes completa do módulo e o build do projeto]
- **Verificação da Etapa**: `[Comando de Build / Validação Global]`
- **Critérios de Aceitação (Code Review)**:
  - Todos os testes (unitários e de regressão) passam com sucesso.
  - Zero regressões funcionais introduzidas.
