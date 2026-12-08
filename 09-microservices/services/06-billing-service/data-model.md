# Modelo de Datos — `06-billing-service` y `07-finance-service`

> **Guía 1 (RAP 593101)** · Ficha `3239188` · Proyecto `resi-complex`  
> **Responsable:** `@FelixJRbyte` · **Rama:** `g1/06-billing-service-FelixJRbyte` · **PR:** `#28`  
> **Servicios a cargo:** `06-billing-service` (`billing_db`) y `07-finance-service` (`finance_approval_db`, alias local `finance_db`)  
> **Motor oficial:** MySQL 8.0 (`ENGINE=InnoDB`, `DEFAULT CHARSET=utf8mb4`, `COLLATE=utf8mb4_unicode_ci`)  
> **Nota de alcance:** Según la regla de servicio pequeño de la Guía 1 (`Rubricas_G1.md`, sección 1.6), se documentan conjuntamente `06-billing-service` y `07-finance-service` (ambos asignados a `@FelixJRbyte` en `09-microservices/service-catalog.md`), respetando estrictamente el patrón **Database per Service** (`ADR-004`): `billing_db` y `finance_approval_db` son esquemas independientes sin llaves foráneas ni consultas cruzadas.

---

## 1. Modelo Conceptual (M1)

### 1.1 Tipo de base de datos seleccionado

- **Tipo:** **Relacional (RDBMS — MySQL 8.0 / InnoDB)**.
- **Coherencia con el servicio:** Tanto el núcleo de facturación (`billing-service`, *Core Domain*) como la aprobación de gastos extraordinarios (`finance-approval-service`) exigen **transacciones ACID**, integridad referencial estricta entre cuotas, tarifas y abonos (así como entre propuestas y votos inmutables de la Junta), cálculos monetarios exactos (`DECIMAL(12,2)`) y restricciones declarativas (`UNIQUE`, `CHECK`) verificables a nivel de motor.

### 1.2 Diagrama conceptual (Mermaid)

Las entidades propias de `06-billing-service` (`TARIFF_CONFIG`, `ADMINISTRATION_FEE`, `PAYMENT`) y de `07-finance-service` (`EXPENSE_PROPOSAL`, `APPROVAL`) se modelan con sus atributos e identificadores. Las entidades pertenecientes a otros microservicios se marcan explícitamente como **referencia externa** (`*_REF_*`) sin modelar sus atributos propios.

> **Relaciones 1:N, N:M y atributos multivaluados:**
> - **Relaciones 1:N:** `TARIFF_CONFIG` → `ADMINISTRATION_FEE`, `ADMINISTRATION_FEE` → `PAYMENT` y `EXPENSE_PROPOSAL` → `APPROVAL`.
> - **Relación N:M:** `EXPENSE_PROPOSAL` ↔ `USER_REF_02` (un miembro de la Junta Directiva vota múltiples propuestas y una propuesta recibe votos de múltiples miembros de la Junta, con restricción de un voto por consejero; se resuelve mediante la entidad asociativa `APPROVAL` con atributos propios de la decisión: `decision`, `comments`, `decided_at`). De forma análoga, `ADMINISTRATION_FEE` ↔ `PERSON_REF_04` se resuelve mediante `PAYMENT` (un propietario o arrendatario activo puede realizar múltiples pagos parciales y una cuota puede ser abonada en varios pagos según `BR-12`).
> - **Atributos multivaluados resueltos en tabla aparte (declarados):** los comprobantes/abonos múltiples de una cuota (`pagos_comprobantes` en 0FN) se resuelven en `payments`, y los votos/observaciones múltiples de una propuesta (`votos_junta` en 0FN) se resuelven en `approvals` (ver detalle en [`normalization.md`](./normalization.md)).

```mermaid
erDiagram
    TARIFF_CONFIG ||--o{ ADMINISTRATION_FEE : "define tarifa de (1,1)-(0,N)"
    ADMINISTRATION_FEE ||--o{ PAYMENT : "se liquida con (1,1)-(0,N)"
    UNIT_REF_03 ||--o{ ADMINISTRATION_FEE : "recibe cobro en (1,1)-(0,N)"
    PERSON_REF_04 ||--o{ PAYMENT : "registra pago en (1,1)-(0,N)"
    USER_REF_02 ||--o{ TARIFF_CONFIG : "configura (1,1)-(0,N)"
    USER_REF_02 ||--o{ PAYMENT : "verifica (0,1)-(0,N)"
    USER_REF_02 ||--o{ EXPENSE_PROPOSAL : "propone (1,1)-(0,N)"
    EXPENSE_PROPOSAL }o--o{ USER_REF_02 : "es votada por N:M via APPROVAL (0,N)-(0,N)"
    EXPENSE_PROPOSAL ||--o{ APPROVAL : "registra voto en (1,1)-(0,N)"
    USER_REF_02 ||--o{ APPROVAL : "emite voto en (1,1)-(0,N)"

    TARIFF_CONFIG {
        char36 id PK
        varchar unit_type "RESIDENTIAL o COMMERCIAL"
        decimal monthly_amount
        date effective_from
        date effective_to
        boolean is_active
    }
    ADMINISTRATION_FEE {
        char36 id PK
        char7 period "YYYY-MM"
        varchar unit_type_at_generation
        decimal total_amount
        decimal paid_amount
        decimal balance
        date due_date
        varchar status
    }
    PAYMENT {
        char36 id PK
        decimal amount_paid
        varchar payment_method
        varchar voucher_url
        varchar status
        timestamp paid_at
    }
    EXPENSE_PROPOSAL {
        char36 id PK
        varchar title
        text description
        decimal amount
        date voting_deadline
        int required_votes
        int approvals_count
        int rejections_count
        varchar status
    }
    APPROVAL {
        char36 id PK
        varchar decision "APPROVED o REJECTED"
        varchar comments
        timestamp decided_at
    }
    UNIT_REF_03 {
        char36 unit_id "Referencia externa: dueño 03-units-service"
    }
    PERSON_REF_04 {
        char36 payer_id "Referencia externa: dueño 04-people-service"
    }
    USER_REF_02 {
        char36 user_id "Referencia externa: dueño 02-auth-service"
    }
```

### 1.3 Traza de entidades a requisitos del análisis

| Entidad | Identificador | Servicio / Esquema | Tipo | Requisitos / HU / Reglas de negocio | Observación |
|---|---|---|---|---|---|
| `TARIFF_CONFIG` | `id` (clave natural `(unit_type, effective_from)`) | `06-billing-service` (`billing_db`) | Propia | `FR09`, `HU-BILL-001`, `BR-10` | Configura tarifas diferenciadas vigentes por tipo de unidad (`RESIDENTIAL` / `COMMERCIAL`) |
| `ADMINISTRATION_FEE` | `id` (clave natural `(unit_id, period)`) | `06-billing-service` (`billing_db`) | Propia | `FR08`, `FR09`, `FR10`, `HU-BILL-001`, `HU-BILL-002`, `BR-10`, `BR-11`, `INV-001`–`INV-005` | Cuota mensual por unidad con tarifa congelada y saldo calculado |
| `PAYMENT` | `id` | `06-billing-service` (`billing_db`) | Propia | `FR10`, `HU-BILL-002`, `BR-11`, `BR-12`, `INV-003`–`INV-005` | Abono parcial o total con comprobante y verificación administrativa (resuelve atributo multivaluado de pagos) |
| `EXPENSE_PROPOSAL` | `id` | `07-finance-service` (`finance_approval_db`) | Propia | `FR17`, `FR18`, `HU-FIN-001`, `HU-FIN-002`, `BR-15`, `AGGR-INV-001` | Propuesta de gasto extraordinario con quórum y fecha límite |
| `APPROVAL` | `id` (clave natural `(expense_proposal_id, decided_by)`) | `07-finance-service` (`finance_approval_db`) | Propia | `FR18`, `HU-FIN-002`, `BR-15`, `AGGR-INV-001`, `AGGR-INV-002` | Entidad asociativa append-only que resuelve la relación N:M entre propuestas y miembros de la Junta |
| `OUTBOX` | `id` (`event_id` único) | `06-billing-service` (`billing_db`) y `07-finance-service` (`finance_approval_db`) | Propia (infraestructura) | `FR08`, `FR10`, `FR17`, `FR18`, `NFR-008`, `ADR-005` | Patrón Transactional Outbox para publicación at-least-once en RabbitMQ |
| `PROCESSED_EVENTS` | `id` (`event_id` único) | `06-billing-service` (`billing_db`) | Propia (infraestructura) | `FR08`, `FR09`, `NFR-008`, `ADR-005` | Registro idempotente de eventos consumidos (`UnitRegistered`, `UnitUpdated`, `PersonRegistered`) |
| `UNIT_REF_03` | `unit_id` | `03-units-service` (`units_db`) | **Referencia externa** | `FR08`, `FR09`, `BR-10` | No se modelan sus atributos; se sincroniza vía eventos `units.unit.*` y API REST |
| `PERSON_REF_04` | `payer_id` | `04-people-service` (`people_db`) | **Referencia externa** | `FR10`, `BR-12`, `BR-16` | No se modelan sus atributos; se valida ocupación activa vía REST y evento `people.person.registered` |
| `USER_REF_02` | `user_id` (`created_by`, `updated_by`, `verified_by`, `decided_by`) | `02-auth-service` (`iam_db`) | **Referencia externa** | `FR10`, `FR17`, `FR18`, `NFR-004`, `ADR-006` | No se modelan sus atributos; identidad validada en claims JWT (`X-User-Id`, `X-User-Roles`) |

---

## 2. Reglas de Transformación Conceptual → Lógico (M2)

| # | Regla aplicada | Dónde se aplicó | Resultado en el modelo lógico |
|---|---|---|---|
| **T1** | Entidad propia → tabla en plural `snake_case` con PK subrogada `CHAR(36)` | `TARIFF_CONFIG`, `ADMINISTRATION_FEE`, `PAYMENT`, `EXPENSE_PROPOSAL`, `APPROVAL` | Tablas `tariff_configs`, `administration_fees`, `payments`, `expense_proposals`, `approvals`, `outbox`, `processed_events` con `id CHAR(36) PRIMARY KEY` |
| **T2** | Relación 1:N interna → FK en el lado «muchos» con `ON DELETE RESTRICT` | `TARIFF_CONFIG` → `ADMINISTRATION_FEE`; `ADMINISTRATION_FEE` → `PAYMENT`; `EXPENSE_PROPOSAL` → `APPROVAL` | `administration_fees.tariff_config_id` (`fk_administration_fees_tariff_configs`), `payments.administration_fee_id` (`fk_payments_administration_fees`), `approvals.expense_proposal_id` (`fk_approvals_expense_proposals`) |
| **T3** | Relación N:M con atributos de relación → tabla asociativa con restricción `UNIQUE` sobre el par de identificadores | `EXPENSE_PROPOSAL` ↔ `USER_REF_02` (voto de Junta con `decision`, `comments`, `decided_at`) | Tabla `approvals` con `id CHAR(36) PK`, `expense_proposal_id FK`, `decided_by` (ref externa sin FK) y `uq_approvals_proposal_member (expense_proposal_id, decided_by)` |
| **T4** | Atributo multivaluado → tabla dependiente separada | Múltiples abonos/comprobantes por cuota (`pagos_comprobantes`) y múltiples votos por propuesta (`votos_junta`) | Tablas `payments` (FK `administration_fee_id`) y `approvals` (FK `expense_proposal_id`) |
| **T5** | Entidad de otro microservicio → columna `<entidad>_id CHAR(36)` **sin `FOREIGN KEY` SQL** (`ADR-004`) | `UNIT_REF_03`, `PERSON_REF_04`, `USER_REF_02` | `administration_fees.unit_id`, `payments.payer_id`, `payments.verified_by`, `approvals.decided_by` y columnas `created_by` / `updated_by`, todas sin FK cruzada |
| **T6** | Clave natural de negocio → restricción `UNIQUE` nombrada | Un cobro por unidad/periodo; una tarifa por tipo/fecha inicio; un voto por miembro/propuesta; un evento único | `uq_administration_fees_unit_period`, `uq_tariff_configs_type_effective`, `uq_approvals_proposal_member`, `uq_outbox_event_id`, `uq_processed_events_event_id` |
| **T7** | Transversalidad de auditoría, borrado lógico y mensajería resiliente | 100 % de las tablas de ambos servicios | Columnas `created_at`, `updated_at`, `created_by`, `updated_by`, `deleted_at` en las 7 tablas + tablas `outbox` y `processed_events` (`ADR-005`) |

---

## 3. Modelo Lógico Relacional (M2)

### 3.1 Diagrama lógico relacional (`erDiagram` con tipos)

> **Frontera entre bases de datos (`ADR-004`):** `billing_db` (`tariff_configs`, `administration_fees`, `payments`, `outbox`, `processed_events`) y `finance_approval_db` (`expense_proposals`, `approvals`, `outbox`) son bases de datos independientes en MySQL 8.0. **No existe ninguna FK SQL entre `billing_db`, `finance_approval_db` ni otros microservicios.**

```mermaid
erDiagram
    tariff_configs ||--o{ administration_fees : "fk_administration_fees_tariff_configs"
    administration_fees ||--o{ payments : "fk_payments_administration_fees"
    expense_proposals ||--o{ approvals : "fk_approvals_expense_proposals"

    tariff_configs {
        char36 id PK
        varchar20 unit_type UK
        decimal12_2 monthly_amount
        date effective_from UK
        date effective_to
        boolean is_active
        timestamp created_at
        timestamp updated_at
        char36 created_by "ref 02-auth-service, sin FK"
        char36 updated_by "ref 02-auth-service, sin FK"
        timestamp deleted_at
    }
    administration_fees {
        char36 id PK
        char36 unit_id UK "ref 03-units-service, sin FK"
        char36 tariff_config_id FK
        char7 period UK
        varchar20 unit_type_at_generation
        decimal12_2 total_amount
        decimal12_2 paid_amount
        decimal12_2 balance "GENERATED STORED"
        date due_date
        varchar20 status
        timestamp created_at
        timestamp updated_at
        char36 created_by "ref 02-auth-service, sin FK"
        char36 updated_by "ref 02-auth-service, sin FK"
        timestamp deleted_at
    }
    payments {
        char36 id PK
        char36 administration_fee_id FK
        char36 payer_id "ref 04-people-service, sin FK"
        decimal12_2 amount_paid
        varchar30 payment_method
        varchar255 voucher_url
        varchar20 status
        char36 verified_by "ref 02-auth-service, sin FK"
        timestamp paid_at
        timestamp created_at
        timestamp updated_at
        char36 created_by "ref 02-auth-service, sin FK"
        char36 updated_by "ref 02-auth-service, sin FK"
        timestamp deleted_at "CHECK IS NULL append-only"
    }
    expense_proposals {
        char36 id PK
        varchar150 title
        text description
        decimal12_2 amount
        date voting_deadline
        int required_votes
        int approvals_count
        int rejections_count
        varchar20 status
        timestamp created_at
        timestamp updated_at
        char36 created_by "ref 02-auth-service, sin FK"
        char36 updated_by "ref 02-auth-service, sin FK"
        timestamp deleted_at
    }
    approvals {
        char36 id PK
        char36 expense_proposal_id FK,UK
        char36 decided_by UK "ref 02-auth-service, sin FK"
        varchar10 decision
        varchar500 comments
        timestamp decided_at
        timestamp created_at
        timestamp updated_at
        char36 created_by "ref 02-auth-service, sin FK"
        char36 updated_by "CHECK IS NULL append-only"
        timestamp deleted_at "CHECK IS NULL append-only"
    }
    outbox {
        char36 id PK
        char36 event_id UK
        varchar100 event_type
        varchar100 aggregate_type
        char36 aggregate_id
        json payload
        varchar150 routing_key
        varchar20 status
        int retry_count
        datetime3 processed_at
        text error_message
        datetime3 created_at
        datetime3 updated_at
        char36 created_by "ref 02-auth-service, sin FK"
        char36 updated_by "ref 02-auth-service, sin FK"
        datetime3 deleted_at
    }
    processed_events {
        char36 id PK
        char36 event_id UK
        varchar100 event_type
        datetime3 processed_at
        datetime3 created_at
        datetime3 updated_at
        char36 created_by "ref 02-auth-service, sin FK"
        char36 updated_by "ref 02-auth-service, sin FK"
        datetime3 deleted_at
    }
```

---

### 3.2 Especificación detallada de tablas y DDL MySQL 8.0

#### Tabla 1: `tariff_configs` (`billing_db` · `06-billing-service`)

Almacena las tarifas mensuales vigentes diferenciadas por tipo de unidad (`RESIDENTIAL` y `COMMERCIAL`) para soportar la generación mensual sin modificar cuotas históricas (`FR09`, `BR-10`).

| Campo | Tipo | Nulo | Descripción | Restricciones |
|---|---|---|---|---|
| `id` | `CHAR(36)` | No | Identificador único UUID v4 de la configuración tarifaria | `PRIMARY KEY` |
| `unit_type` | `VARCHAR(20)` | No | Tipo de unidad al que aplica la tarifa | `uq_tariff_configs_type_effective`, `chk_tariff_configs_unit_type` (`IN ('RESIDENTIAL','COMMERCIAL')`) |
| `monthly_amount` | `DECIMAL(12,2)` | No | Valor mensual de administración en pesos colombianos (COP) | `chk_tariff_configs_amount` (`> 0`) |
| `effective_from` | `DATE` | No | Fecha desde la cual rige la tarifa | `uq_tariff_configs_type_effective` |
| `effective_to` | `DATE` | Sí | Fecha de fin de vigencia (`NULL` si sigue vigente) | `chk_tariff_configs_dates` (`IS NULL OR effective_to >= effective_from`) |
| `is_active` | `BOOLEAN` | No | Bandera de vigencia operativa actual | `DEFAULT TRUE` |
| `created_at` | `TIMESTAMP` | No | Fecha y hora UTC de creación | `DEFAULT CURRENT_TIMESTAMP` |
| `updated_at` | `TIMESTAMP` | No | Fecha y hora UTC de última actualización | `DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` |
| `created_by` | `CHAR(36)` | No | Usuario administrador que registró la tarifa | Referencia externa a `02-auth-service` (`iam_db.users.id`, sin FK; validado por JWT) |
| `updated_by` | `CHAR(36)` | Sí | Usuario administrador que modificó la tarifa | Referencia externa a `02-auth-service` (`iam_db.users.id`, sin FK; validado por JWT) |
| `deleted_at` | `TIMESTAMP` | Sí | Marca de borrado lógico (`NULL` = registro activo) | `DEFAULT NULL` |

```sql
CREATE TABLE tariff_configs (
  id             CHAR(36)      NOT NULL,
  unit_type      VARCHAR(20)   NOT NULL,
  monthly_amount DECIMAL(12,2) NOT NULL,
  effective_from DATE          NOT NULL,
  effective_to   DATE          NULL,
  is_active      BOOLEAN       NOT NULL DEFAULT TRUE,

  created_at     TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at     TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  created_by     CHAR(36)      NOT NULL,  -- Ref externa → 02-auth-service (iam_db.users.id), sin FK
  updated_by     CHAR(36)      NULL,      -- Ref externa → 02-auth-service (iam_db.users.id), sin FK
  deleted_at     TIMESTAMP     NULL,

  PRIMARY KEY (id),
  CONSTRAINT uq_tariff_configs_type_effective UNIQUE (unit_type, effective_from),
  CONSTRAINT chk_tariff_configs_unit_type CHECK (unit_type IN ('RESIDENTIAL', 'COMMERCIAL')),
  CONSTRAINT chk_tariff_configs_amount CHECK (monthly_amount > 0),
  CONSTRAINT chk_tariff_configs_dates CHECK (effective_to IS NULL OR effective_to >= effective_from),

  INDEX idx_tariff_configs_type_active (unit_type, is_active, effective_from),
  INDEX idx_tariff_configs_deleted_at (deleted_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
```

---

#### Tabla 2: `administration_fees` (`billing_db` · `06-billing-service`)

Registra cada cuota mensual de administración generada para una unidad, congelando el tipo de unidad y el valor en el momento de emisión (`FR08`, `FR09`, `FR10`, `BR-10`, `BR-11`).

| Campo | Tipo | Nulo | Descripción | Restricciones |
|---|---|---|---|---|
| `id` | `CHAR(36)` | No | Identificador único UUID v4 de la cuota | `PRIMARY KEY` |
| `unit_id` | `CHAR(36)` | No | Identificador de la unidad facturada | `uq_administration_fees_unit_period`; referencia externa a `03-units-service` (`units_db.units.id`, sin FK; sincronizado por eventos RabbitMQ `units.unit.*` y API REST) |
| `tariff_config_id` | `CHAR(36)` | No | Configuración tarifaria aplicada al generar la cuota | `fk_administration_fees_tariff_configs` → `tariff_configs(id) ON DELETE RESTRICT` |
| `period` | `CHAR(7)` | No | Periodo de facturación en formato `YYYY-MM` | `uq_administration_fees_unit_period`, `chk_administration_fees_period` (`REGEXP '^[0-9]{4}-(0[1-9]|1[0-2])$'`) |
| `unit_type_at_generation` | `VARCHAR(20)` | No | Instantánea inmutable del tipo de unidad al generar la cuota (`INV-002`) | `chk_administration_fees_unit_type` (`IN ('RESIDENTIAL','COMMERCIAL')`) |
| `total_amount` | `DECIMAL(12,2)` | No | Valor total de la cuota en COP congelado al emitirla | `chk_administration_fees_total_amount` (`> 0`) |
| `paid_amount` | `DECIMAL(12,2)` | No | Suma acumulada de pagos aprobados en COP | `DEFAULT 0.00`, `chk_administration_fees_paid_amount` (`>= 0 AND <= total_amount`) |
| `balance` | `DECIMAL(12,2)` | No | Saldo pendiente calculado automáticamente | `GENERATED ALWAYS AS (total_amount - paid_amount) STORED` |
| `due_date` | `DATE` | No | Fecha límite de pago oportuno | `NOT NULL` |
| `status` | `VARCHAR(20)` | No | Estado del ciclo de vida de la cuota | `DEFAULT 'PENDING'`, `chk_administration_fees_status` (`IN ('PENDING','PARTIALLY_PAID','PAID','OVERDUE')`) |
| `created_at` | `TIMESTAMP` | No | Fecha y hora UTC de creación | `DEFAULT CURRENT_TIMESTAMP` |
| `updated_at` | `TIMESTAMP` | No | Fecha y hora UTC de última actualización | `DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` |
| `created_by` | `CHAR(36)` | No | Usuario administrador que lanzó la generación mensual | Referencia externa a `02-auth-service` (`iam_db.users.id`, sin FK; validado por JWT) |
| `updated_by` | `CHAR(36)` | Sí | Usuario que actualizó el estado o saldo de la cuota | Referencia externa a `02-auth-service` (`iam_db.users.id`, sin FK; validado por JWT) |
| `deleted_at` | `TIMESTAMP` | Sí | Marca de borrado lógico (`NULL` = registro activo) | `DEFAULT NULL` |

```sql
CREATE TABLE administration_fees (
  id                      CHAR(36)      NOT NULL,
  unit_id                 CHAR(36)      NOT NULL,  -- Ref externa → 03-units-service (units_db.units.id), sin FK
  tariff_config_id        CHAR(36)      NOT NULL,
  period                  CHAR(7)       NOT NULL,
  unit_type_at_generation VARCHAR(20)   NOT NULL,
  total_amount            DECIMAL(12,2) NOT NULL,
  paid_amount             DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  balance                 DECIMAL(12,2) GENERATED ALWAYS AS (total_amount - paid_amount) STORED,
  due_date                DATE          NOT NULL,
  status                  VARCHAR(20)   NOT NULL DEFAULT 'PENDING',

  created_at              TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at              TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  created_by              CHAR(36)      NOT NULL,  -- Ref externa → 02-auth-service (iam_db.users.id), sin FK
  updated_by              CHAR(36)      NULL,      -- Ref externa → 02-auth-service (iam_db.users.id), sin FK
  deleted_at              TIMESTAMP     NULL,

  PRIMARY KEY (id),
  CONSTRAINT fk_administration_fees_tariff_configs FOREIGN KEY (tariff_config_id)
    REFERENCES tariff_configs(id) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT uq_administration_fees_unit_period UNIQUE (unit_id, period),
  CONSTRAINT chk_administration_fees_period CHECK (period REGEXP '^[0-9]{4}-(0[1-9]|1[0-2])$'),
  CONSTRAINT chk_administration_fees_unit_type CHECK (unit_type_at_generation IN ('RESIDENTIAL', 'COMMERCIAL')),
  CONSTRAINT chk_administration_fees_total_amount CHECK (total_amount > 0),
  CONSTRAINT chk_administration_fees_paid_amount CHECK (paid_amount >= 0 AND paid_amount <= total_amount),
  CONSTRAINT chk_administration_fees_status CHECK (status IN ('PENDING', 'PARTIALLY_PAID', 'PAID', 'OVERDUE')),

  INDEX idx_administration_fees_tariff_config_id (tariff_config_id),
  INDEX idx_administration_fees_unit_status (unit_id, status),
  INDEX idx_administration_fees_status_due_date (status, due_date),
  INDEX idx_administration_fees_deleted_at (deleted_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
```

---

#### Tabla 3: `payments` (`billing_db` · `06-billing-service`)

Libro auxiliar append-only de abonos parciales o pagos totales presentados por propietarios o arrendatarios activos sobre una cuota de administración (`FR10`, `BR-11`, `BR-12`).

| Campo | Tipo | Nulo | Descripción | Restricciones |
|---|---|---|---|---|
| `id` | `CHAR(36)` | No | Identificador único UUID v4 del pago | `PRIMARY KEY` |
| `administration_fee_id` | `CHAR(36)` | No | Cuota de administración a la que se aplica el pago | `fk_payments_administration_fees` → `administration_fees(id) ON DELETE RESTRICT` |
| `payer_id` | `CHAR(36)` | No | Persona (propietario o arrendatario activo) que efectúa el pago | Referencia externa a `04-people-service` (`people_db.person.id`, sin FK; validado por API REST `GET /api/v1/units/{unitId}/occupancies` y evento `PersonRegistered`) |
| `amount_paid` | `DECIMAL(12,2)` | No | Monto abonado en pesos colombianos (COP) | `chk_payments_amount_paid` (`> 0`) |
| `payment_method` | `VARCHAR(30)` | No | Medio de pago utilizado | `DEFAULT 'BANK_TRANSFER'`, `chk_payments_method` (`IN ('BANK_TRANSFER','CASH','ONLINE')`) |
| `voucher_url` | `VARCHAR(255)` | Sí | URL HTTPS del comprobante de pago cargado | `NULL` permitido |
| `status` | `VARCHAR(20)` | No | Estado de verificación del comprobante | `DEFAULT 'PENDING_VERIFICATION'`, `chk_payments_status` (`IN ('PENDING_VERIFICATION','APPROVED','REJECTED')`) |
| `verified_by` | `CHAR(36)` | Sí | Administrador que aprobó o rechazó el comprobante | Referencia externa a `02-auth-service` (`iam_db.users.id`, sin FK; validado por JWT) |
| `paid_at` | `TIMESTAMP` | No | Fecha y hora UTC de registro del pago | `DEFAULT CURRENT_TIMESTAMP` |
| `created_at` | `TIMESTAMP` | No | Fecha y hora UTC de creación del registro | `DEFAULT CURRENT_TIMESTAMP` |
| `updated_at` | `TIMESTAMP` | No | Fecha y hora UTC de verificación/actualización | `DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` |
| `created_by` | `CHAR(36)` | No | Usuario autenticado que registró el abono | Referencia externa a `02-auth-service` (`iam_db.users.id`, sin FK; validado por JWT) |
| `updated_by` | `CHAR(36)` | Sí | Usuario administrador que actualizó la verificación | Referencia externa a `02-auth-service` (`iam_db.users.id`, sin FK; validado por JWT) |
| `deleted_at` | `TIMESTAMP` | Sí | Columna estándar de borrado lógico bloqueada por regla contable append-only | `DEFAULT NULL`, `chk_payments_append_only` (`deleted_at IS NULL`) |

```sql
CREATE TABLE payments (
  id                    CHAR(36)      NOT NULL,
  administration_fee_id CHAR(36)      NOT NULL,
  payer_id              CHAR(36)      NOT NULL,  -- Ref externa → 04-people-service (people_db.person.id), sin FK
  amount_paid           DECIMAL(12,2) NOT NULL,
  payment_method        VARCHAR(30)   NOT NULL DEFAULT 'BANK_TRANSFER',
  voucher_url           VARCHAR(255)  NULL,
  status                VARCHAR(20)   NOT NULL DEFAULT 'PENDING_VERIFICATION',
  verified_by           CHAR(36)      NULL,      -- Ref externa → 02-auth-service (iam_db.users.id), sin FK
  paid_at               TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,

  created_at            TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at            TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  created_by            CHAR(36)      NOT NULL,  -- Ref externa → 02-auth-service (iam_db.users.id), sin FK
  updated_by            CHAR(36)      NULL,      -- Ref externa → 02-auth-service (iam_db.users.id), sin FK
  deleted_at            TIMESTAMP     NULL,

  PRIMARY KEY (id),
  CONSTRAINT fk_payments_administration_fees FOREIGN KEY (administration_fee_id)
    REFERENCES administration_fees(id) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT chk_payments_amount_paid CHECK (amount_paid > 0),
  CONSTRAINT chk_payments_method CHECK (payment_method IN ('BANK_TRANSFER', 'CASH', 'ONLINE')),
  CONSTRAINT chk_payments_status CHECK (status IN ('PENDING_VERIFICATION', 'APPROVED', 'REJECTED')),
  CONSTRAINT chk_payments_append_only CHECK (deleted_at IS NULL),

  INDEX idx_payments_administration_fee_id (administration_fee_id),
  INDEX idx_payments_payer_id_paid_at (payer_id, paid_at),
  INDEX idx_payments_status (status),
  INDEX idx_payments_deleted_at (deleted_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
```

---

#### Tabla 4: `expense_proposals` (`finance_approval_db` · `07-finance-service`)

Almacena las propuestas de gastos extraordinarios sometidas por el Administrador a votación colegiada de la Junta Directiva (`FR17`, `FR18`, `BR-15`).

| Campo | Tipo | Nulo | Descripción | Restricciones |
|---|---|---|---|---|
| `id` | `CHAR(36)` | No | Identificador único UUID v4 de la propuesta | `PRIMARY KEY` |
| `title` | `VARCHAR(150)` | No | Título resumido de la propuesta de gasto | `NOT NULL` |
| `description` | `TEXT` | No | Justificación técnica, alcance y cotización del gasto | `NOT NULL` |
| `amount` | `DECIMAL(12,2)` | No | Monto estimado del gasto extraordinario en COP | `chk_expense_proposals_amount` (`> 0`) |
| `voting_deadline` | `DATE` | No | Fecha límite para emitir votos de Junta | `NOT NULL` |
| `required_votes` | `INT` | No | Número mínimo de votos iguales requeridos para resolver por quórum | `DEFAULT 3`, `chk_expense_proposals_quorum` (`> 0`) |
| `approvals_count` | `INT` | No | Conteo acumulado de votos `APPROVED` actualizado transaccionalmente | `DEFAULT 0`, `chk_expense_proposals_counts` (`>= 0`) |
| `rejections_count` | `INT` | No | Conteo acumulado de votos `REJECTED` actualizado transaccionalmente | `DEFAULT 0`, `chk_expense_proposals_counts` (`>= 0`) |
| `status` | `VARCHAR(20)` | No | Estado de la propuesta (`UNDER_REVIEW`, `APPROVED`, `REJECTED`) | `DEFAULT 'UNDER_REVIEW'`, `chk_expense_proposals_status` |
| `created_at` | `TIMESTAMP` | No | Fecha y hora UTC de radicación | `DEFAULT CURRENT_TIMESTAMP` |
| `updated_at` | `TIMESTAMP` | No | Fecha y hora UTC de última actualización | `DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` |
| `created_by` | `CHAR(36)` | No | Usuario `ADMINISTRATOR` que propuso el gasto | Referencia externa a `02-auth-service` (`iam_db.users.id`, sin FK; validado por JWT) |
| `updated_by` | `CHAR(36)` | Sí | Usuario que desencadenó el último cambio de estado | Referencia externa a `02-auth-service` (`iam_db.users.id`, sin FK; validado por JWT) |
| `deleted_at` | `TIMESTAMP` | Sí | Marca de borrado lógico (`NULL` = registro activo) | `DEFAULT NULL` |

```sql
CREATE TABLE expense_proposals (
  id               CHAR(36)      NOT NULL,
  title            VARCHAR(150)  NOT NULL,
  description      TEXT          NOT NULL,
  amount           DECIMAL(12,2) NOT NULL,
  voting_deadline  DATE          NOT NULL,
  required_votes   INT           NOT NULL DEFAULT 3,
  approvals_count  INT           NOT NULL DEFAULT 0,
  rejections_count INT           NOT NULL DEFAULT 0,
  status           VARCHAR(20)   NOT NULL DEFAULT 'UNDER_REVIEW',

  created_at       TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at       TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  created_by       CHAR(36)      NOT NULL,  -- Ref externa → 02-auth-service (iam_db.users.id), sin FK
  updated_by       CHAR(36)      NULL,      -- Ref externa → 02-auth-service (iam_db.users.id), sin FK
  deleted_at       TIMESTAMP     NULL,

  PRIMARY KEY (id),
  CONSTRAINT chk_expense_proposals_amount CHECK (amount > 0),
  CONSTRAINT chk_expense_proposals_quorum CHECK (required_votes > 0),
  CONSTRAINT chk_expense_proposals_counts CHECK (approvals_count >= 0 AND rejections_count >= 0),
  CONSTRAINT chk_expense_proposals_status CHECK (status IN ('UNDER_REVIEW', 'APPROVED', 'REJECTED')),

  INDEX idx_expense_proposals_status_deadline (status, voting_deadline),
  INDEX idx_expense_proposals_created_by (created_by),
  INDEX idx_expense_proposals_deleted_at (deleted_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
```

---

#### Tabla 5: `approvals` (`finance_approval_db` · `07-finance-service`)

Registro inmutable (append-only) de cada voto emitido por un miembro de la Junta Directiva (`BOARD`) sobre una propuesta de gasto (`FR18`, `BR-15`, `AGGR-INV-002`). Resuelve la relación N:M entre `expense_proposals` y los consejeros (`USER_REF_02`).

| Campo | Tipo | Nulo | Descripción | Restricciones |
|---|---|---|---|---|
| `id` | `CHAR(36)` | No | Identificador único UUID v4 del voto | `PRIMARY KEY` |
| `expense_proposal_id` | `CHAR(36)` | No | Propuesta de gasto sobre la cual se emite el voto | `fk_approvals_expense_proposals` → `expense_proposals(id) ON DELETE RESTRICT`, `uq_approvals_proposal_member` |
| `decided_by` | `CHAR(36)` | No | Miembro de la Junta Directiva (`BOARD`) que votó | `uq_approvals_proposal_member`; referencia externa a `02-auth-service` (`iam_db.users.id`, sin FK; validado por JWT) |
| `decision` | `VARCHAR(10)` | No | Sentido inmutable del voto | `chk_approvals_decision` (`IN ('APPROVED','REJECTED')`) |
| `comments` | `VARCHAR(500)` | Sí | Motivación o salvedad opcional del consejero (`HU-FIN-002`) | `NULL` permitido |
| `decided_at` | `TIMESTAMP` | No | Fecha y hora UTC exacta en que se emitió el voto | `DEFAULT CURRENT_TIMESTAMP` |
| `created_at` | `TIMESTAMP` | No | Fecha y hora UTC de inserción | `DEFAULT CURRENT_TIMESTAMP` |
| `updated_at` | `TIMESTAMP` | No | Fecha y hora UTC (inmutable, igual a `created_at`) | `DEFAULT CURRENT_TIMESTAMP` |
| `created_by` | `CHAR(36)` | No | Usuario `BOARD` autor del registro (coincide con `decided_by`) | Referencia externa a `02-auth-service` (`iam_db.users.id`, sin FK; validado por JWT) |
| `updated_by` | `CHAR(36)` | Sí | Columna estándar de auditoría fijada en `NULL` por inmutabilidad | `chk_approvals_immutable` (`updated_by IS NULL`) |
| `deleted_at` | `TIMESTAMP` | Sí | Columna estándar de borrado lógico fijada en `NULL` por inmutabilidad | `chk_approvals_immutable` (`deleted_at IS NULL`) |

```sql
CREATE TABLE approvals (
  id                  CHAR(36)     NOT NULL,
  expense_proposal_id CHAR(36)     NOT NULL,
  decided_by          CHAR(36)     NOT NULL,  -- Ref externa → 02-auth-service (iam_db.users.id), sin FK
  decision            VARCHAR(10)  NOT NULL,
  comments            VARCHAR(500) NULL,
  decided_at          TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,

  created_at          TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at          TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by          CHAR(36)     NOT NULL,  -- Ref externa → 02-auth-service (iam_db.users.id), sin FK
  updated_by          CHAR(36)     NULL,
  deleted_at          TIMESTAMP    NULL,

  PRIMARY KEY (id),
  CONSTRAINT fk_approvals_expense_proposals FOREIGN KEY (expense_proposal_id)
    REFERENCES expense_proposals(id) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT uq_approvals_proposal_member UNIQUE (expense_proposal_id, decided_by),
  CONSTRAINT chk_approvals_decision CHECK (decision IN ('APPROVED', 'REJECTED')),
  CONSTRAINT chk_approvals_immutable CHECK (updated_by IS NULL AND deleted_at IS NULL),

  INDEX idx_approvals_expense_proposal_id (expense_proposal_id),
  INDEX idx_approvals_decided_by (decided_by),
  INDEX idx_approvals_deleted_at (deleted_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
```

---

#### Tabla 6: `outbox` (`billing_db` y `finance_approval_db` · Patrón Transactional Outbox)

Garantiza atomicidad entre los cambios de dominio y la publicación de eventos hacia RabbitMQ (`FeeGenerated`, `FeePaid` en `billing_db`; `ExpenseProposalCreated`, `ExpenseProposalApproved`, `ExpenseProposalRejected` en `finance_approval_db`) conforme a `ADR-005` y `NFR-008`.

| Campo | Tipo | Nulo | Descripción | Restricciones |
|---|---|---|---|---|
| `id` | `CHAR(36)` | No | Identificador único UUID v4 de la fila en outbox | `PRIMARY KEY` |
| `event_id` | `CHAR(36)` | No | Identificador único del evento de dominio para deduplicación | `uq_outbox_event_id` |
| `event_type` | `VARCHAR(100)` | No | Nombre del evento de dominio publicado | `NOT NULL` |
| `aggregate_type` | `VARCHAR(100)` | No | Nombre del agregado origen (`AdministrationFee`, `ExpenseProposal`) | `NOT NULL` |
| `aggregate_id` | `CHAR(36)` | No | UUID del agregado afectado | `NOT NULL` |
| `payload` | `JSON` | No | Carga útil serializada del evento (sin credenciales ni PII sensible) | `NOT NULL` |
| `routing_key` | `VARCHAR(150)` | No | Clave de enrutamiento en el exchange `resicomplex.events` | `NOT NULL` |
| `status` | `VARCHAR(20)` | No | Estado de despacho al broker | `DEFAULT 'PENDING'`, `chk_outbox_status` (`IN ('PENDING','PUBLISHED','FAILED')`) |
| `retry_count` | `INT` | No | Número de reintentos de publicación realizados | `DEFAULT 0`, `chk_outbox_retry_count` (`>= 0`) |
| `processed_at` | `DATETIME(3)` | Sí | Fecha/hora UTC con milisegundos de publicación exitosa | `DEFAULT NULL` |
| `error_message` | `TEXT` | Sí | Detalle del último error técnico al publicar en RabbitMQ | `DEFAULT NULL` |
| `created_at` | `DATETIME(3)` | No | Fecha/hora UTC con milisegundos de inserción | `DEFAULT CURRENT_TIMESTAMP(3)` |
| `updated_at` | `DATETIME(3)` | No | Fecha/hora UTC con milisegundos de última actualización | `DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3)` |
| `created_by` | `CHAR(36)` | Sí | Usuario que originó la transacción (o `NULL` si fue proceso automático) | Referencia externa a `02-auth-service` (`iam_db.users.id`, sin FK) |
| `updated_by` | `CHAR(36)` | Sí | Identificador técnico/usuario que actualizó el estado de despacho | Referencia externa a `02-auth-service` (`iam_db.users.id`, sin FK) |
| `deleted_at` | `DATETIME(3)` | Sí | Marca de archivado/borrado lógico tras ventana de retención (`NULL` = activo) | `DEFAULT NULL` |

```sql
CREATE TABLE outbox (
  id             CHAR(36)     NOT NULL,
  event_id       CHAR(36)     NOT NULL,
  event_type     VARCHAR(100) NOT NULL,
  aggregate_type VARCHAR(100) NOT NULL,
  aggregate_id   CHAR(36)     NOT NULL,
  payload        JSON         NOT NULL,
  routing_key    VARCHAR(150) NOT NULL,
  status         VARCHAR(20)  NOT NULL DEFAULT 'PENDING',
  retry_count    INT          NOT NULL DEFAULT 0,
  processed_at   DATETIME(3)  NULL,
  error_message  TEXT         NULL,

  created_at     DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updated_at     DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  created_by     CHAR(36)     NULL,  -- Ref externa → 02-auth-service (iam_db.users.id), sin FK
  updated_by     CHAR(36)     NULL,  -- Ref externa → 02-auth-service (iam_db.users.id), sin FK
  deleted_at     DATETIME(3)  NULL,

  PRIMARY KEY (id),
  CONSTRAINT uq_outbox_event_id UNIQUE (event_id),
  CONSTRAINT chk_outbox_status CHECK (status IN ('PENDING', 'PUBLISHED', 'FAILED')),
  CONSTRAINT chk_outbox_retry_count CHECK (retry_count >= 0),

  INDEX idx_outbox_status_created_at (status, created_at),
  INDEX idx_outbox_aggregate_id (aggregate_id),
  INDEX idx_outbox_deleted_at (deleted_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
```

---

#### Tabla 7: `processed_events` (`billing_db` · `06-billing-service`)

Registra los identificadores de eventos ya consumidos desde RabbitMQ (`UnitRegistered`, `UnitUpdated`, `PersonRegistered`) para garantizar idempotencia ante entregas duplicadas (`ADR-005`).

| Campo | Tipo | Nulo | Descripción | Restricciones |
|---|---|---|---|---|
| `id` | `CHAR(36)` | No | Identificador único UUID v4 del registro de control | `PRIMARY KEY` |
| `event_id` | `CHAR(36)` | No | UUID del evento externo ya procesado | `uq_processed_events_event_id` |
| `event_type` | `VARCHAR(100)` | No | Tipo de evento consumido (`UnitRegistered`, `UnitUpdated`, `PersonRegistered`) | `NOT NULL` |
| `processed_at` | `DATETIME(3)` | No | Fecha/hora UTC con milisegundos en que se completó el procesamiento | `DEFAULT CURRENT_TIMESTAMP(3)` |
| `created_at` | `DATETIME(3)` | No | Fecha/hora UTC con milisegundos de inserción | `DEFAULT CURRENT_TIMESTAMP(3)` |
| `updated_at` | `DATETIME(3)` | No | Fecha/hora UTC con milisegundos de última actualización | `DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3)` |
| `created_by` | `CHAR(36)` | Sí | Identificador de usuario/proceso consumidor (`NULL` para worker RabbitMQ) | Referencia externa a `02-auth-service` (`iam_db.users.id`, sin FK) |
| `updated_by` | `CHAR(36)` | Sí | Identificador de usuario/proceso que actualizó el registro (`NULL` habitual) | Referencia externa a `02-auth-service` (`iam_db.users.id`, sin FK) |
| `deleted_at` | `DATETIME(3)` | Sí | Marca de purga lógica tras ventana de retención (`NULL` = activo) | `DEFAULT NULL` |

```sql
CREATE TABLE processed_events (
  id           CHAR(36)     NOT NULL,
  event_id     CHAR(36)     NOT NULL,
  event_type   VARCHAR(100) NOT NULL,
  processed_at DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3),

  created_at   DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updated_at   DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  created_by   CHAR(36)     NULL,  -- Ref externa → 02-auth-service (iam_db.users.id), sin FK
  updated_by   CHAR(36)     NULL,  -- Ref externa → 02-auth-service (iam_db.users.id), sin FK
  deleted_at   DATETIME(3)  NULL,

  PRIMARY KEY (id),
  CONSTRAINT uq_processed_events_event_id UNIQUE (event_id),

  INDEX idx_processed_events_type_processed_at (event_type, processed_at),
  INDEX idx_processed_events_deleted_at (deleted_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
```

---

### 3.3 Referencias externas entre microservicios (sin FK SQL)

| Tabla y columna local | Servicio dueño | Tabla origen | Mecanismo de sincronización / validación |
|---|---|---|---|
| `administration_fees.unit_id` | `03-units-service` (`:8083`) | `units_db.units.id` | Consumo asíncrono RabbitMQ (`units.unit.registered`, `units.unit.updated`) y consulta síncrona REST `GET /api/v1/units/{id}` |
| `payments.payer_id` | `04-people-service` (`:8085`) | `people_db.person.id` | Consulta REST `GET /api/v1/units/{unitId}/occupancies` (verifica ocupación `ACTIVE` para `:own`, `BR-12`) y consumo RabbitMQ `people.person.registered` |
| `payments.verified_by`, `approvals.decided_by`, `*.created_by`, `*.updated_by` | `02-auth-service` (`:8081`) | `iam_db.users.id` | Validación sin estado mediante JWT firmado verificado por `01-api-gateway` y headers confiables `X-User-Id` / `X-User-Roles` (`ADR-006`) |

---

### 3.4 Índices justificados por consultas concretas

| Índice | Tabla | Columnas | Consulta concreta que justifica el índice |
|---|---|---|---|
| `idx_administration_fees_unit_status` | `administration_fees` | `(unit_id, status)` | `SELECT * FROM administration_fees WHERE unit_id = ? AND status IN ('PENDING','PARTIALLY_PAID','OVERDUE') AND deleted_at IS NULL;` — Estado de cuenta propio (`FR10`) y chequeo de cartera de `03-units-service` (`BR-05`). |
| `idx_administration_fees_status_due_date` | `administration_fees` | `(status, due_date)` | `SELECT * FROM administration_fees WHERE status IN ('PENDING','PARTIALLY_PAID') AND due_date < CURRENT_DATE AND deleted_at IS NULL;` — Proceso diario de marcación de cuotas vencidas (`OVERDUE`) y cartera morosa. |
| `idx_payments_administration_fee_id` | `payments` | `(administration_fee_id)` | `SELECT * FROM payments WHERE administration_fee_id = ? ORDER BY paid_at DESC;` — Detalle de abonos y comprobantes asociados a una cuota (`FR10`). |
| `idx_payments_payer_id_paid_at` | `payments` | `(payer_id, paid_at)` | `SELECT * FROM payments WHERE payer_id = ? ORDER BY paid_at DESC LIMIT 20;` — Historial de pagos efectuados por un propietario o arrendatario. |
| `idx_tariff_configs_type_active` | `tariff_configs` | `(unit_type, is_active, effective_from)` | `SELECT * FROM tariff_configs WHERE unit_type = ? AND is_active = TRUE AND deleted_at IS NULL ORDER BY effective_from DESC LIMIT 1;` — Obtención de tarifa vigente durante la generación masiva mensual (`FR08`, `FR09`, `NFR-001` < 300 ms). |
| `idx_expense_proposals_status_deadline` | `expense_proposals` | `(status, voting_deadline)` | `SELECT * FROM expense_proposals WHERE status = 'UNDER_REVIEW' AND voting_deadline >= CURRENT_DATE AND deleted_at IS NULL ORDER BY voting_deadline ASC;` — Bandeja de propuestas abiertas para votación de la Junta (`FR17`, `FR18`). |
| `idx_approvals_expense_proposal_id` | `approvals` | `(expense_proposal_id)` | `SELECT * FROM approvals WHERE expense_proposal_id = ? ORDER BY decided_at ASC;` — Acta de votación y trazabilidad de decisiones de una propuesta (`FR18`). |
| `idx_outbox_status_created_at` | `outbox` | `(status, created_at)` | `SELECT * FROM outbox WHERE status = 'PENDING' AND deleted_at IS NULL ORDER BY created_at ASC LIMIT 50;` — Polling del relay Outbox hacia RabbitMQ (`ADR-005`). |

---

## 4. Verificación del Estándar de Nombrado y Modelado del Equipo (D2)

Verificación sistemática de las 9 reglas de [`06-data/modeling-conventions.md`](../../../06-data/modeling-conventions.md) sobre **el 100 % de las 7 tablas** (`tariff_configs`, `administration_fees`, `payments`, `expense_proposals`, `approvals`, `outbox`, `processed_events`):

| # | Regla del equipo (`modeling-conventions.md`) | Cumple en mis 7 tablas | Corrección realizada frente al borrador previo de Fase 1 |
|---|---|---|---|
| **R1** | Tablas en plural, minúsculas y `snake_case`, sin prefijos (`tbl_`) ni acentos | **Sí** *(con nota de `outbox`)* | Se alineó `fees` → `administration_fees` y `expense_votes` → `approvals`, y se incorporó `tariff_configs`. Nota: `outbox` mantiene el nombre canónico consensuado por el equipo en `06-data/models.md` y `G1-README-entrega.md` para el patrón Transactional Outbox. |
| **R2** | Columnas en minúsculas y `snake_case`, descriptivas, sin abreviaturas opacas; booleanos con `is_` | **Sí** | Se estandarizaron `estimated_amount` → `amount`, `proposed_by` → `created_by`, `board_member_id` → `decided_by`, `vote` → `decision`, `unit_type` → `unit_type_at_generation`, y booleano `is_active` en `tariff_configs`. |
| **R3** | FK interna como `<entidad_singular>_id` y restricción `fk_<tabla>_<referenciada>` con `ON DELETE` explícito; prohibidas las FK entre servicios | **Sí** | Se renombró `payments.fee_id` (`fk_payments_fee`) → `payments.administration_fee_id` (`fk_payments_administration_fees`), `approvals` → `fk_approvals_expense_proposals` y se agregó `fk_administration_fees_tariff_configs`, todas con `ON DELETE RESTRICT`. Cero FK hacia `units_db`, `people_db` o `iam_db`. |
| **R4** | Identificador `id CHAR(36) NOT NULL` con `PRIMARY KEY (id)` en todas las tablas | **Sí** | Se migró `VARCHAR(36)` de Fase 1 a `CHAR(36)` en todas las columnas UUID y se agregó `id CHAR(36) PRIMARY KEY` en `processed_events` (manteniendo `uq_processed_events_event_id` sobre `event_id`). |
| **R5** | Fechas y horas en UTC con `TIMESTAMP` (o `DATETIME(3)` en eventos/outbox) y sufijo `_at`; nunca `VARCHAR` | **Sí** | Todas las marcas temporales usan `TIMESTAMP` UTC (`created_at`, `updated_at`, `deleted_at`, `paid_at`, `decided_at`) o `DATETIME(3)` en `outbox`/`processed_events`; fechas de calendario usan `DATE`. |
| **R6** | Auditoría (`created_at`, `updated_at`, `created_by`, `updated_by`) y borrado lógico (`deleted_at TIMESTAMP NULL`) en todas las tablas | **Sí** | Se incorporaron las 5 columnas en el **100 % de las 7 tablas** (antes faltaban `created_by`/`updated_by` en todas y `deleted_at` en `payments`, `approvals`, `outbox`, `processed_events`). En `payments` y `approvals`, `CHECK (deleted_at IS NULL)` + permisos RBAC aseguran inmutabilidad contable/append-only sin violar R6. |
| **R7** | Índices nombrados `idx_<tabla>_<columna(s)>` en todas las FK internas y columnas de consulta frecuente | **Sí** | Se renombraron índices abreviados (`idx_fees_unit`, `idx_proposals_status`) al formato completo `idx_<tabla>_<columna(s)>` y se indexaron todas las FK y columnas `deleted_at`. |
| **R8** | Restricciones únicas `uq_<tabla>_<columna(s)>` y de dominio `chk_<tabla>_<regla>` | **Sí** | Se agregaron `uq_tariff_configs_type_effective`, `uq_administration_fees_unit_period`, `uq_approvals_proposal_member`, `uq_outbox_event_id`, `uq_processed_events_event_id` y `chk_*` en montos, estados, formatos de periodo y rangos de fechas. |
| **R9** | Referencias entre servicios como `<entidad_singular>_id CHAR(36)` sin `FOREIGN KEY` SQL, documentando dueño y sincronización | **Sí** | Documentadas en la sección 3.3 (`unit_id` → `03-units-service`, `payer_id` → `04-people-service`, `verified_by`/`decided_by`/`created_by`/`updated_by` → `02-auth-service`) con su mecanismo REST/RabbitMQ/JWT. |

---

## 5. Selección y Justificación del Motor de Base de Datos (D3)

| Elemento | Contenido |
|---|---|
| **Motor y versión seleccionados** | **MySQL 8.0** (`ENGINE=InnoDB`, `DEFAULT CHARSET=utf8mb4`, `COLLATE=utf8mb4_unicode_ci`) |
| **Condición concreta 1 (Transacciones ACID financieras)** | Al aprobar un pago (`FR10`) se deben actualizar atómicamente `payments.status`, `administration_fees.paid_amount`/`status` e insertar el evento `FeePaid` en `outbox` dentro de la misma transacción ACID; lo mismo ocurre al registrar un voto en `approvals`, incrementar `approvals_count`/`rejections_count`, resolver `expense_proposals.status` y emitir `ExpenseProposalApproved`/`Rejected` en `outbox` (`FR18`). |
| **Condición concreta 2 (Integridad declarativa y precisión monetaria)** | Las reglas financieras críticas (`total_amount > 0`, `0 <= paid_amount <= total_amount`, `amount_paid > 0`, columna generada `balance = total_amount - paid_amount`, unicidad de `(unit_id, period)` y de `(expense_proposal_id, decided_by)`, y `ON DELETE RESTRICT`) requieren tipos `DECIMAL(12,2)` exactos y restricciones `CHECK`/`UNIQUE`/`FK` aplicadas directamente por el motor. |
| **Condición concreta 3 (Patrones de consulta e indexación compuesta)** | La generación masiva mensual (`POST /api/v1/fees/generate`, `NFR-001`: P95 < 300 ms a 50 RPS), la consulta de cartera vencida (`(status, due_date)`), los estados de cuenta por unidad (`(unit_id, status)`) y el polling ordenado de `outbox` (`(status, created_at)`) se optimizan mediante índices B-Tree compuestos en InnoDB. |
| **Condición concreta 4 (Aislamiento y ecosistema del equipo)** | Compatible nativamente con Spring Boot 4.0.8, Hibernate (`ddl-auto=validate`), Flyway (`flyway-mysql`) y el esquema de despliegue en Docker del equipo (`ADR-004`). |
| **Alternativa descartada y razón** | **MongoDB (motor documental NoSQL):** se descarta porque las entidades de facturación y aprobación financiera tienen esquema estrictamente estructurado y estable, requieren aritmética decimal exacta y restricciones declarativas (`CHECK`, `UNIQUE`, FKs internas entre cuota–pago y propuesta–voto) con transacciones multi-tabla frecuentes; la flexibilidad de esquema documental no aporta valor y desplazaría validaciones críticas a la capa de aplicación aumentando el riesgo de inconsistencias contables. |
| **Coherencia arquitectónica** | Totalmente alineado con `01-context/scope.md`, `05-architecture/overview.md`, `ADR-004` (*Database per Service*), `ADR-005` (*Outbox*) y la guía de selección de motores de `06-data/models.md`. |

---

## 6. Documentos relacionados de la entrega (Guía 1)

- Normalización paso a paso (`M3`): [`normalization.md`](./normalization.md)
- Políticas de seguridad, roles y datos personales (`D4` y `D5`): [`data-security.md`](./data-security.md)
- Modelo lógico detallado del servicio hermano: [`07-finance-service/data-model.md`](../07-finance-service/data-model.md)
- Índice de modelos del equipo: [`06-data/models.md`](../../../06-data/models.md)
- Diccionario de datos (`D1`): [`06-data/data-dictionary.md`](../../../06-data/data-dictionary.md)
- Matriz de propiedad (`D6`): [`09-microservices/data-ownership-matrix.md`](../../data-ownership-matrix.md)
