# Normalización Paso a Paso (`0FN → 3FN`) — `06-billing-service` y `07-finance-service` (M3)

> **Guía 1 (RAP 593101)** · Ficha `3239188` · Proyecto `resi-complex`  
> **Responsable:** `@FelixJRbyte` · **Rama:** `g1/06-billing-service-FelixJRbyte` · **PR:** `#28`  
> **Modelo lógico final correspondiente:** [`data-model.md`](./data-model.md) y [`07-finance-service/data-model.md`](../07-finance-service/data-model.md)

Este documento demuestra la normalización completa (`0FN → 1FN → 2FN → 3FN`) de **dos conjuntos de tablas propios** de los servicios asignados a `@FelixJRbyte`:

1. **Caso 1 (`06-billing-service`):** Planilla plana de cobro mensual y pagos parciales → derivación de `tariff_configs`, `administration_fees` y `payments` (evidencia de **llave primaria compuesta con dependencias parciales en 2FN** y **dependencia transitiva en 3FN**).
2. **Caso 2 (`07-finance-service`):** Acta plana de propuestas de gasto extraordinario y votos de la Junta Directiva → derivación de `expense_proposals` y `approvals` (evidencia de **llave primaria compuesta con dependencia parcial en 2FN** y **dependencia transitiva en 3FN**).

---

## Caso 1 (`06-billing-service`): Cobro mensual de administración y abonos (`tariff_configs`, `administration_fees`, `payments`)

### 1.1 Estado inicial — `0FN` (sin normalizar)

En la operación manual previa del conjunto (hoja de cálculo de cartera), toda la información de la tarifa, la cuota mensual por unidad y sus múltiples comprobantes de pago se registraba en una sola tabla plana:

```text
facturacion_pagos_0fn(
  unit_id,
  period,
  tariff_config_id,
  tariff_unit_type,
  tariff_monthly_amount,
  tariff_effective_from,
  tariff_effective_to,
  total_amount,
  due_date,
  fee_status,
  pagos_comprobantes   -- Atributo multivaluado / grupo repetitivo: "pago1|monto|metodo|url|estado; pago2|..."
)
```

- **Llave primaria en 0FN:** `(unit_id, period)` *(compuesta)*.
- **Problemas detectados:**
  - `pagos_comprobantes` almacena múltiples pagos parciales y URLs de comprobantes concatenados en una sola celda (viola 1FN).
  - La tarifa (`tariff_unit_type`, `tariff_monthly_amount`, `tariff_effective_from`, `tariff_effective_to`) se repite en cada unidad y cada mes, generando anomalías de inserción, actualización y borrado.

---

### 1.2 Paso a `1FN` (Atomicidad — eliminación de grupos repetitivos y atributos multivaluados)

Se descompone el grupo repetitivo `pagos_comprobantes` para que cada celda contenga un único valor escalar atómico (un registro por cada abono realizado sobre una cuota) y el periodo se restringe al formato atómico `YYYY-MM` (`CHAR(7)`):

```text
cuotas_pagos_1fn(
  unit_id,                 -- PK (parte 1)
  period,                  -- PK (parte 2)
  payment_id,              -- PK (parte 3)
  tariff_config_id,
  tariff_unit_type,
  tariff_monthly_amount,
  tariff_effective_from,
  tariff_effective_to,
  total_amount,
  due_date,
  fee_status,
  payer_id,
  amount_paid,
  payment_method,
  voucher_url,
  payment_status,
  verified_by,
  paid_at
)
```

- **Llave primaria compuesta en 1FN:** `(unit_id, period, payment_id)`.
- **Dependencias funcionales (DF) identificadas en 1FN:**
  - `DF1 (parcial): (unit_id, period) → tariff_config_id, tariff_unit_type, tariff_monthly_amount, tariff_effective_from, tariff_effective_to, total_amount, due_date, fee_status`  
    *(Estos atributos dependen solo de `(unit_id, period)` y NO de `payment_id`.)*
  - `DF2 (parcial): payment_id → payer_id, amount_paid, payment_method, voucher_url, payment_status, verified_by, paid_at`  
    *(Cada pago individual se identifica únicamente por `payment_id`.)*
  - `DF3 (transitiva): (unit_id, period) → tariff_config_id → tariff_unit_type, tariff_monthly_amount, tariff_effective_from, tariff_effective_to`  
    *(Los atributos de la tarifa dependen de `tariff_config_id`, que es un atributo no clave.)*

---

### 1.3 Paso a `2FN` (Eliminación de dependencias parciales sobre la llave compuesta)

Se eliminan `DF1` y `DF2` separando los atributos que dependen de la cuota mensual de los atributos que dependen de cada pago individual. Además, siguiendo la convención `R4` del equipo (`06-data/modeling-conventions.md`), se asigna una clave primaria subrogada `id CHAR(36)` a `administration_fees` preservando la clave candidata `UNIQUE (unit_id, period)`:

**Antes (1FN — 1 tabla con PK compuesta `(unit_id, period, payment_id)`):**
- `cuotas_pagos_1fn(unit_id, period, payment_id, tariff_config_id, tariff_unit_type, tariff_monthly_amount, tariff_effective_from, tariff_effective_to, total_amount, due_date, fee_status, payer_id, amount_paid, payment_method, voucher_url, payment_status, verified_by, paid_at)`

**Después (2FN — 2 tablas):**

```text
administration_fees_2fn(
  id PK,
  unit_id UK,
  period UK,
  tariff_config_id,
  tariff_unit_type,
  tariff_monthly_amount,
  tariff_effective_from,
  tariff_effective_to,
  total_amount,
  due_date,
  status
)

payments(
  id PK,
  administration_fee_id FK → administration_fees_2fn(id),
  payer_id,
  amount_paid,
  payment_method,
  voucher_url,
  status,
  verified_by,
  paid_at
)
```

- **Verificación de 2FN:**
  - En `payments`, todos los atributos no clave dependen totalmente de `id`.
  - En `administration_fees_2fn`, todos los atributos no clave dependen totalmente de `id` (y de la clave candidata `(unit_id, period)`).
  - **Violación remanente:** persiste la dependencia transitiva `DF3`: `id → tariff_config_id → (tariff_unit_type, tariff_monthly_amount, tariff_effective_from, tariff_effective_to)`.

---

### 1.4 Paso a `3FN` (Eliminación de dependencias transitivas)

Se elimina la dependencia transitiva `DF3` extrayendo la tabla `tariff_configs` con sus atributos propios y dejando en `administration_fees` únicamente la llave foránea interna `tariff_config_id`:

**Antes (2FN — con dependencia transitiva en `administration_fees_2fn`):**
- `administration_fees_2fn(id, unit_id, period, tariff_config_id, tariff_unit_type, tariff_monthly_amount, tariff_effective_from, tariff_effective_to, total_amount, due_date, status)`

**Después (3FN — 3 tablas alineadas al modelo lógico):**

```text
tariff_configs(
  id PK,
  unit_type UK,
  monthly_amount,
  effective_from UK,
  effective_to,
  is_active,
  created_at, updated_at, created_by, updated_by, deleted_at
)

administration_fees(
  id PK,
  unit_id UK,
  tariff_config_id FK → tariff_configs(id),
  period UK,
  unit_type_at_generation,   -- Instantánea histórica justificada (ver sección 3)
  total_amount,              -- Valor congelado al emitir la cuota (ver sección 3)
  paid_amount,               -- Acumulador transaccional justificado (ver sección 3)
  balance,                   -- Columna generada STORED (ver sección 3)
  due_date,
  status,
  created_at, updated_at, created_by, updated_by, deleted_at
)

payments(
  id PK,
  administration_fee_id FK → administration_fees(id),
  payer_id,
  amount_paid,
  payment_method,
  voucher_url,
  status,
  verified_by,
  paid_at,
  created_at, updated_at, created_by, updated_by, deleted_at
)
```

| Paso | Violación encontrada | Acción aplicada | Resultado |
|---|---|---|---|
| **0FN → 1FN** | `pagos_comprobantes` no atómico (múltiples pagos/vouchers en una celda) | Atomización en filas por `(unit_id, period, payment_id)` y estandarización de `period` (`YYYY-MM`) | `cuotas_pagos_1fn` con PK compuesta `(unit_id, period, payment_id)` |
| **1FN → 2FN** | Dependencias parciales sobre PK compuesta (`DF1` y `DF2`) | Separación en `administration_fees_2fn` (cuota mensual) y `payments` (abonos individuales con FK `administration_fee_id`) | Sin dependencias parciales |
| **2FN → 3FN** | Dependencia transitiva `id → tariff_config_id → (tariff_unit_type, tariff_monthly_amount, tariff_effective_from, tariff_effective_to)` (`DF3`) | Extracción de `tariff_configs` y referencia por FK `tariff_config_id` | `tariff_configs`, `administration_fees` y `payments` en 3FN |

---

## Caso 2 (`07-finance-service`): Propuestas de gasto extraordinario y votaciones de Junta (`expense_proposals`, `approvals`)

### 2.1 Estado inicial — `0FN` (sin normalizar)

En las actas manuales de la Junta Directiva, cada propuesta de gasto extraordinario y la lista de votos/comentarios de los consejeros se concentraban en un único registro plano junto con los datos de contacto del administrador proponente y del consejero votante:

```text
actas_propuestas_0fn(
  expense_proposal_id,
  title,
  description,
  amount,
  voting_deadline,
  required_votes,
  proposal_status,
  created_by,
  proposer_email,          -- Dato de otro contexto (02-auth-service) que genera dependencia transitiva
  proposer_role,           -- Dato de otro contexto (02-auth-service) que genera dependencia transitiva
  votos_junta              -- Atributo multivaluado: "consejero1|nombre|APPROVED|comentario; consejero2|..."
)
```

- **Problemas detectados:**
  - `votos_junta` agrupa múltiples votos y comentarios en una sola celda (viola 1FN).
  - `proposer_email` y `proposer_role` se repiten en cada propuesta del mismo administrador (dependencia transitiva y violación de propiedad de datos de `02-auth-service`).

---

### 2.2 Paso a `1FN` (Atomicidad — separación de votos individuales)

Se atomiza `votos_junta` de modo que cada fila representa exactamente el voto de un miembro de la Junta sobre una propuesta (`BR-15`: un voto por miembro por propuesta):

```text
propuestas_votos_1fn(
  expense_proposal_id,     -- PK (parte 1)
  decided_by,              -- PK (parte 2)
  title,
  description,
  amount,
  voting_deadline,
  required_votes,
  proposal_status,
  created_by,
  proposer_email,
  proposer_role,
  board_member_email,
  decision,
  comments,
  decided_at
)
```

- **Llave primaria compuesta en 1FN:** `(expense_proposal_id, decided_by)`.
- **Dependencias funcionales (DF) identificadas en 1FN:**
  - `DF1 (parcial): expense_proposal_id → title, description, amount, voting_deadline, required_votes, proposal_status, created_by, proposer_email, proposer_role`  
    *(Depende únicamente de `expense_proposal_id`, parte de la llave compuesta.)*
  - `DF2 (parcial): decided_by → board_member_email`  
    *(Depende únicamente de `decided_by`, parte de la llave compuesta.)*
  - `DF3 (completa): (expense_proposal_id, decided_by) → decision, comments, decided_at`  
    *(El sentido del voto, su comentario y la fecha dependen de la combinación propuesta + consejero.)*
  - `DF4 (transitiva): expense_proposal_id → created_by → proposer_email, proposer_role`  
    *(Los datos del proponente dependen transitivamente de `created_by`.)*

---

### 2.3 Paso a `2FN` (Eliminación de dependencias parciales sobre la llave compuesta)

Se separan las propiedades de la propuesta (`DF1`) de los votos individuales (`DF3`), resolviendo la relación N:M entre `expense_proposals` y los miembros de Junta (`decided_by`) mediante la tabla asociativa `approvals` con `UNIQUE (expense_proposal_id, decided_by)`:

**Antes (1FN — 1 tabla con PK compuesta `(expense_proposal_id, decided_by)`):**
- `propuestas_votos_1fn(expense_proposal_id, decided_by, title, description, amount, voting_deadline, required_votes, proposal_status, created_by, proposer_email, proposer_role, board_member_email, decision, comments, decided_at)`

**Después (2FN — 2 tablas; `board_member_email` se descarta de `approvals` por pertenecer a `02-auth-service`):**

```text
expense_proposals_2fn(
  id PK,
  title,
  description,
  amount,
  voting_deadline,
  required_votes,
  status,
  created_by,
  proposer_email,          -- Todavía genera dependencia transitiva DF4
  proposer_role            -- Todavía genera dependencia transitiva DF4
)

approvals(
  id PK,
  expense_proposal_id FK → expense_proposals_2fn(id),
  decided_by,              -- UK junto con expense_proposal_id
  decision,
  comments,
  decided_at
)
```

- **Verificación de 2FN:**
  - En `approvals`, `decision`, `comments` y `decided_at` dependen completamente de la combinación `(expense_proposal_id, decided_by)` (y de su clave subrogada `id`).
  - **Violación remanente:** en `expense_proposals_2fn` persiste la dependencia transitiva `DF4`: `id → created_by → (proposer_email, proposer_role)`.

---

### 2.4 Paso a `3FN` (Eliminación de dependencias transitivas y frontera de microservicio)

Se elimina la dependencia transitiva `DF4` removiendo `proposer_email` y `proposer_role` de `expense_proposals_2fn`. Por el principio **Database per Service** (`ADR-004`), esos atributos residen exclusivamente en `02-auth-service` (`iam_db.users`), por lo que `07-finance-service` conserva únicamente el identificador lógico `created_by CHAR(36)` (sin FK SQL):

**Antes (2FN — con dependencia transitiva en `expense_proposals_2fn`):**
- `expense_proposals_2fn(id, title, description, amount, voting_deadline, required_votes, status, created_by, proposer_email, proposer_role)`

**Después (3FN — 2 tablas alineadas al modelo lógico):**

```text
expense_proposals(
  id PK,
  title,
  description,
  amount,
  voting_deadline,
  required_votes,
  approvals_count,         -- Contador transaccional justificado (ver sección 3)
  rejections_count,        -- Contador transaccional justificado (ver sección 3)
  status,
  created_at, updated_at, created_by, updated_by, deleted_at
)

approvals(
  id PK,
  expense_proposal_id FK → expense_proposals(id),
  decided_by,              -- Ref externa 02-auth-service; UNIQUE (expense_proposal_id, decided_by)
  decision,
  comments,
  decided_at,
  created_at, updated_at, created_by, updated_by, deleted_at
)
```

| Paso | Violación encontrada | Acción aplicada | Resultado |
|---|---|---|---|
| **0FN → 1FN** | `votos_junta` multivaluado (varios votos y comentarios en una celda) | Atomización en una fila por voto `(expense_proposal_id, decided_by)` | `propuestas_votos_1fn` con PK compuesta `(expense_proposal_id, decided_by)` |
| **1FN → 2FN** | Dependencias parciales `DF1` (sobre `expense_proposal_id`) y `DF2` (sobre `decided_by`) | Separación en `expense_proposals_2fn` y tabla asociativa `approvals` con FK `expense_proposal_id` y `uq_approvals_proposal_member` | Sin dependencias parciales |
| **2FN → 3FN** | Dependencia transitiva `id → created_by → (proposer_email, proposer_role)` (`DF4`) | Eliminación de atributos de usuario (dueño `02-auth-service`); se mantiene únicamente la referencia lógica `created_by` | `expense_proposals` y `approvals` en 3FN |

---

## 3. Declaración y justificación de desnormalizaciones controladas e instantáneas históricas

El modelo lógico final (`data-model.md`) coincide exactamente con las tablas obtenidas en 3FN. Se declaran de forma transparente las siguientes columnas derivadas o instantáneas históricas para evitar que se intenten «normalizar» erróneamente:

| Tabla y columna | Naturaleza | Justificación técnica y de negocio | Mecanismo de consistencia |
|---|---|---|---|
| `administration_fees.unit_type_at_generation` | **Instantánea histórica** (no redundancia viva) | `FR09`, `BR-10` e `INV-002` exigen congelar el tipo de unidad al emitir la cuota: si la unidad cambia de `RESIDENTIAL` a `COMMERCIAL` en `03-units-service` en un mes futuro, las facturas históricas nunca deben alterarse. | Se copia una vez al crear la cuota y es inmutable en el dominio. |
| `administration_fees.total_amount` | **Valor pactado al momento de emisión** (no redundancia viva) | Depende de la cuota emitida en ese periodo y no de actualizaciones futuras de `tariff_configs.monthly_amount` (análogo a un precio pactado en facturación). | Se fija al generar la cuota usando la tarifa vigente en `tariff_configs`. |
| `administration_fees.paid_amount` y `balance` | **Desnormalización controlada + columna generada `STORED`** | Evita recalcular `SUM(payments.amount_paid)` en cada consulta de estado de cuenta o cartera (`NFR-001` < 300 ms) y permite aplicar en el motor la restricción `chk_administration_fees_paid_amount (paid_amount >= 0 AND paid_amount <= total_amount)` (`INV-005`). | `paid_amount` se actualiza en la misma transacción ACID que aprueba el pago en `payments`; `balance` es calculada automáticamente por MySQL (`GENERATED ALWAYS AS (total_amount - paid_amount) STORED`). |
| `expense_proposals.approvals_count` y `rejections_count` | **Desnormalización controlada (contadores agregados)** | Permite evaluar el quórum (`required_votes`) y disparar la resolución terminal (`APPROVED` / `REJECTED`) en O(1) sin agregaciones `COUNT(*)` bajo bloqueos concurrentes (`FR18`, `NFR-001`). | Se incrementan en la misma transacción ACID que inserta la fila inmutable en `approvals`, resguardados por `chk_expense_proposals_counts` y `uq_approvals_proposal_member`. |

---

## 4. Verificación de tablas de infraestructura (`outbox` y `processed_events`)

- **`outbox`:** Todos sus atributos (`event_id`, `event_type`, `aggregate_type`, `aggregate_id`, `payload`, `routing_key`, `status`, `retry_count`, `processed_at`, `error_message` y auditoría) dependen exclusivamente de la clave primaria simple `id` (y de la clave candidata `event_id`). No existen dependencias parciales ni transitivas. El campo `payload JSON` es una instantánea inmutable serializada del evento de dominio exigida por el patrón **Transactional Outbox** (`ADR-005`), no una entidad relacional a consultar por columnas.
- **`processed_events`:** Todos sus atributos (`event_id`, `event_type`, `processed_at` y auditoría) dependen únicamente de `id` (y de la clave candidata `event_id`), cumpliendo 3FN sin excepciones.
