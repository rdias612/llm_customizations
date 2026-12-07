# Template Arquitetural: Monólito Modular (Modular Monolith)

Este template define a topologia canônica e as convenções para scaffolding de projetos baseados no padrão **Monólito Modular**, combinando a simplicidade de implantação de uma unidade única (*single deployable unit*) com a alta coesão e baixo acoplamento de sistemas orientados a módulos de domínio bem delimitados.

---

## 1. Princípios de Isolamento e Fronteiras de Módulo (Module Boundaries)

1. **Alta Coesão Interna, Baixo Acoplamento Externo**:
   - Cada módulo encapsula seu próprio modelo de dados, regras de negócio e adaptadores.
2. **API Pública Estrita (`api/` ou `public/`)**:
   - Módulos externos **só podem importar** tipos, interfaces de serviço e contratos exportados explicitamente através do diretório `api/` de outro módulo.
   - É estritamente proibido importar detalhes internos (`internal/`, `core/` ou `infra/`) de um módulo vizinho.
3. **Shared Kernel Minimalista (`shared/`)**:
   - Apenas primitivos transversais estritamente necessários (ex.: logger base, erro base, tipos utilitários universais).
   - Proibido transformar `shared/` em repositório de código genérico ou entidades de negócio.
4. **Composição na Raiz (`app/` ou `server/`)**:
   - A camada `app/` é responsável pela inicialização, injeção de dependências e composição de todos os módulos.

```mermaid
flowchart TD
    subgraph AppComposition ["Camada de Composição: app/ (Bootstrap & DI)"]
        Server["HTTP Server / DI Container"]
    end

    subgraph ModuleA ["Módulo: users"]
        UsersAPI["api/ (Contratos Públicos & Interfaces)"]
        UsersInternal["internal/ (Entidades, UseCases e Regras)"]
        UsersInfra["infra/ (DB, Tabelas, Repositórios)"]
        UsersInternal --> UsersAPI
        UsersInfra --> UsersInternal
    end

    subgraph ModuleB ["Módulo: billing"]
        BillingAPI["api/ (Contratos Públicos & Interfaces)"]
        BillingInternal["internal/ (Entidades, UseCases e Regras)"]
        BillingInfra["infra/ (DB, Tabelas, Repositórios)"]
        BillingInternal --> BillingAPI
        BillingInfra --> BillingInternal
    end

    subgraph SharedKernel ["shared/ (Primitivos & Logger)"]
    end

    Server --> ModuleA & ModuleB
    BillingInternal -. "Consome apenas via api/" .-> UsersAPI
    ModuleA -. "Usa utilitários" .-> SharedKernel
    ModuleB -. "Usa utilitários" .-> SharedKernel
```

---

## 2. Árvore de Diretórios Canônica

### Exemplo TypeScript / Node.js

```text
<project-root>/
├── src/
│   ├── modules/
│   │   ├── users/
│   │   │   ├── api/
│   │   │   │   ├── user-service.interface.ts
│   │   │   │   ├── user.dto.ts
│   │   │   │   └── index.ts                 # Ponto único de exportação pública
│   │   │   ├── internal/
│   │   │   │   ├── user.entity.ts
│   │   │   │   ├── user.service.ts
│   │   │   │   └── create-user.usecase.ts
│   │   │   ├── infra/
│   │   │   │   ├── user.repository.ts
│   │   │   │   └── user.controller.ts
│   │   │   └── index.ts                     # Exporta apenas o conteúdo de api/
│   │   │
│   │   └── notifications/
│   │       ├── api/
│   │       │   ├── notification-service.interface.ts
│   │       │   └── index.ts
│   │       ├── internal/
│   │       │   ├── email.sender.ts
│   │       │   └── notify-user.handler.ts
│   │       └── infra/
│   │           └── smtp.client.ts
│   │
│   ├── shared/
│   │   ├── errors/
│   │   │   └── app.error.ts
│   │   ├── logger/
│   │   │   └── logger.ts
│   │   └── types/
│   │       └── result.type.ts
│   │
│   ├── app/
│   │   ├── router.ts                        # Agregação de rotas dos módulos
│   │   └── container.ts                     # Injeção de dependências
│   │
│   └── main.ts                              # Inicialização do processo
├── tests/
│   ├── integration/
│   └── e2e/
├── .gitignore
├── package.json
├── tsconfig.json
└── README.md
```

### Exemplo Python

```text
<project-root>/
├── src/
│   └── app/
│       ├── modules/
│       │   ├── users/
│       │   │   ├── api/
│       │   │   │   ├── __init__.py
│       │   │   │   ├── dto.py
│       │   │   │   └── service_interface.py
│       │   │   ├── internal/
│       │   │   │   ├── __init__.py
│       │   │   │   ├── models.py
│       │   │   │   └── service.py
│       │   │   └── infra/
│       │   │       ├── __init__.py
│       │   │       └── repository.py
│       │   └── orders/
│       │       ├── api/
│       │       ├── internal/
│       │       └── infra/
│       ├── shared/
│       │   ├── errors.py
│       │   └── logger.py
│       ├── main.py
│       └── composition.py
├── tests/
├── .gitignore
├── pyproject.toml
└── README.md
```

---

## 3. Stubs e Contratos Exemplares

### Contrato Público do Módulo (`src/modules/users/api/`)

```typescript
// src/modules/users/api/user.dto.ts
export interface UserDTO {
  id: string;
  name: string;
  email: string;
}

// src/modules/users/api/user-service.interface.ts
import { UserDTO } from "./user.dto";

export interface IUserService {
  findById(id: string): Promise<UserDTO | null>;
  create(data: { name: string; email: string }): Promise<UserDTO>;
}

// src/modules/users/api/index.ts
export * from "./user.dto";
export * from "./user-service.interface";
```

### Consumo Seguro por Outro Módulo (`src/modules/notifications/internal/`)

```typescript
// src/modules/notifications/internal/notify-user.handler.ts
// ✅ CORRETO: consome apenas a API pública de outro módulo
import { IUserService } from "../../users/api";

export class NotifyUserHandler {
  constructor(private readonly userService: IUserService) {}

  async handle(userId: string, message: string): Promise<void> {
    const user = await this.userService.findById(userId);
    if (!user) {
      throw new Error("Usuário destinatário não localizado");
    }

    // Lógica de envio de notificação...
  }
}
```

```typescript
// ❌ INCORRETO / VIOLAÇÃO DE BOUNDARY:
// import { UserEntity } from "../../users/internal/user.entity"; // PROIBIDO
```

---

## 4. Garantia de Fronteiras (Enforcement de Boundaries)

Para manter a integridade modular no longo prazo e prevenir acoplamento acidental:

1. **Convenção de Export no `index.ts` de cada módulo**:
   ```typescript
   // src/modules/users/index.ts
   // Apenas a API pública é exportada para a aplicação e outros módulos
   export * from "./api";
   ```
2. **Regra de Lint recomendada (ESLint `no-restricted-imports`)**:
   ```json
   {
     "rules": {
       "no-restricted-imports": [
         "error",
         {
           "patterns": [
             {
               "group": ["@modules/*/internal/**", "**/modules/*/internal/**"],
               "message": "Violação de Fronteira: não é permitido importar submódulos internos de outro módulo. Consuma apenas através de api/."
             }
           ]
         }
       ]
     }
   }
   ```
3. **Configuração de Path Aliases no `tsconfig.json`**:
   ```json
   {
     "compilerOptions": {
       "baseUrl": ".",
       "paths": {
         "@modules/*": ["src/modules/*"],
         "@shared/*": ["src/shared/*"],
         "@app/*": ["src/app/*"]
       }
     }
   }
   ```
