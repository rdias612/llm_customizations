# Template Arquitetural: Clean Architecture

Este template define a topologia canônica e as convenções para scaffolding de projetos baseados em **Clean Architecture** (Arquitetura Limpa / Portas e Adaptadores).

---

## 1. Topologia de Camadas e Regra de Dependência

A regra fundamental e inegociável da Clean Architecture é a **Regra de Dependência**:
> *As dependências de código-fonte devem apontar unicamente para dentro, em direção às políticas de negócio de mais alto nível.*

```mermaid
flowchart TD
    subgraph Infrastructure ["Camada 4: Infrastructure (Frameworks, Drivers, DB)"]
        subgraph Adapters ["Camada 3: Adapters (Controllers, Repositories, Presenters)"]
            subgraph UseCases ["Camada 2: Use Cases (Regras de Aplicação, DTOs)"]
                subgraph Domain ["Camada 1: Domain (Entidades, Interfaces/Ports)"]
                end
            end
        end
    end

    Infrastructure --> Adapters
    Adapters --> UseCases
    UseCases --> Domain
```

### Camadas Canônicas

1. **`domain/` (Entidades e Regras de Negócio Críticas)**:
   - Contém entidades puras, objetos de valor (*Value Objects*), tipos fundamentais e exceções de domínio.
   - Declara as **Portas de Repositório e Serviços** (interfaces abstratas) necessárias pelo domínio.
   - **Regra de Ouro**: Zero dependências de frameworks, ORMs ou bibliotecas externas de infraestrutura.
2. **`usecases/` (ou `application/` — Regras de Negócio da Aplicação)**:
   - Orquestra o fluxo de dados entre as entidades e as portas do domínio para cumprir um caso de uso específico.
   - Contém DTOs (*Data Transfer Objects*) de entrada (*Input/Request*) e saída (*Output/Response*).
   - Não conhece detalhes de transporte HTTP, persistência em SQL ou telas.
3. **`adapters/` (ou `interface/` — Adaptadores de Interface)**:
   - Converte os dados entre o formato mais conveniente para os casos de uso e o formato mais conveniente para agentes externos.
   - Inclui:
     - **Controllers / Presenters**: manipulam requisições HTTP/CLI e formatam saídas.
     - **Implementações de Repositório**: implementam as portas definidas no `domain` conectando com ORMs/DBs.
     - **Mappers**: realizam conversão bidirecional entre modelos de persistência e entidades de domínio.
4. **`infrastructure/` (Frameworks e Detalhes de Baixo Nível)**:
   - Contém o servidor HTTP (Express, Fastify, FastAPI, etc.), instâncias de clientes de banco de dados (Prisma, Drizzle, SQLAlchemy, etc.), drivers de mensageria e leitura de variáveis de ambiente.
   - Ponto de entrada (*Bootstrap / Main*) onde ocorre a composição de dependências (*Dependency Injection*).

---

## 2. Árvore de Diretórios Canônica

### Exemplo TypeScript / Node.js

```text
<project-root>/
├── src/
│   ├── domain/
│   │   ├── entities/
│   │   │   └── user.entity.ts
│   │   ├── ports/
│   │   │   └── user-repository.port.ts
│   │   └── errors/
│   │       └── domain.error.ts
│   ├── usecases/
│   │   ├── create-user/
│   │   │   ├── create-user.usecase.ts
│   │   │   ├── create-user.dto.ts
│   │   │   └── create-user.spec.ts
│   │   └── ports/
│   │       └── hash-service.port.ts
│   ├── adapters/
│   │   ├── controllers/
│   │   │   └── user.controller.ts
│   │   ├── repositories/
│   │   │   └── in-memory-user.repository.ts
│   │   └── presenters/
│   │       └── user.presenter.ts
│   ├── infrastructure/
│   │   ├── http/
│   │   │   ├── server.ts
│   │   │   └── routes.ts
│   │   ├── config/
│   │   │   └── env.ts
│   │   └── database/
│   │       └── connection.ts
│   └── main.ts
├── tests/
│   └── e2e/
│       └── user-flow.e2e.spec.ts
├── .gitignore
├── package.json
├── tsconfig.json
└── README.md
```

### Exemplo Python

```text
<project-root>/
├── src/
│   └── my_project/
│       ├── domain/
│       │   ├── entities/
│       │   │   └── user.py
│       │   ├── ports/
│       │   │   └── user_repository.py
│       │   └── exceptions.py
│       ├── usecases/
│       │   └── create_user/
│       │       ├── usecase.py
│       │       └── dto.py
│       ├── adapters/
│       │   ├── controllers/
│       │   │   └── user_controller.py
│       │   └── repositories/
│       │       └── memory_user_repository.py
│       ├── infrastructure/
│       │   ├── api/
│       │   │   └── app.py
│       │   └── config.py
│       └── main.py
├── tests/
│   ├── unit/
│   └── integration/
├── .gitignore
├── pyproject.toml
└── README.md
```

---

## 3. Stubs e Contratos Exemplares

### Domain Entity & Port (`src/domain/`)

```typescript
// src/domain/entities/user.entity.ts
export interface UserProps {
  id: string;
  name: string;
  email: string;
  createdAt: Date;
}

export class User {
  constructor(private readonly props: UserProps) {
    if (!props.email.includes("@")) {
      throw new Error("Formato de e-mail inválido");
    }
  }

  get id(): string { return this.props.id; }
  get name(): string { return this.props.name; }
  get email(): string { return this.props.email; }
  get createdAt(): Date { return this.props.createdAt; }
}

// src/domain/ports/user-repository.port.ts
export interface UserRepositoryPort {
  save(user: User): Promise<void>;
  findByEmail(email: string): Promise<User | null>;
}
```

### Use Case (`src/usecases/create-user/`)

```typescript
// src/usecases/create-user/create-user.usecase.ts
import { User } from "../../domain/entities/user.entity";
import { UserRepositoryPort } from "../../domain/ports/user-repository.port";
import { CreateUserInput, CreateUserOutput } from "./create-user.dto";

export class CreateUserUseCase {
  constructor(private readonly userRepo: UserRepositoryPort) {}

  async execute(input: CreateUserInput): Promise<CreateUserOutput> {
    const existing = await this.userRepo.findByEmail(input.email);
    if (existing) {
      throw new Error("Usuário já cadastrado com este e-mail");
    }

    const user = new User({
      id: crypto.randomUUID(),
      name: input.name,
      email: input.email,
      createdAt: new Date(),
    });

    await this.userRepo.save(user);

    return {
      id: user.id,
      name: user.name,
      email: user.email,
    };
  }
}
```

---

## 4. Configurações Recomendadas de Tooling

### Path Aliases no `tsconfig.json`

```json
{
  "compilerOptions": {
    "target": "ES2022",
    "module": "NodeNext",
    "moduleResolution": "NodeNext",
    "strict": true,
    "esModuleInterop": true,
    "skipLibCheck": true,
    "baseUrl": ".",
    "paths": {
      "@domain/*": ["src/domain/*"],
      "@usecases/*": ["src/usecases/*"],
      "@adapters/*": ["src/adapters/*"],
      "@infra/*": ["src/infrastructure/*"]
    }
  },
  "include": ["src/**/*"]
}
```

### Scripts Padronizados no `package.json`

```json
{
  "scripts": {
    "build": "tsc",
    "typecheck": "tsc --noEmit",
    "test": "vitest run",
    "test:watch": "vitest",
    "lint": "biome check src/"
  }
}
```
