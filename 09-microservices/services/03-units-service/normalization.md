# Evidencia de normalización (`0FN → 3FN`) — `03-units-service` y `04-people-service`

> **Responsable:** `@AlexandraVargass` · **Guía 1 (RAP 593101 — Artefacto M3)**  
> **Rama / PR:** `g1/03-units-service-AlexandraVargass` · PR `#27`  
> Se normalizan paso a paso **dos tablas propias** del alcance asignado: una partiendo de una **llave primaria compuesta** (eliminando 1FN multivaluado + 2FN dependencia parcial + 3FN) y otra eliminando **dependencias transitivas y grupos opcionales** (3FN), contrastadas contra el estado inicial de la Fase 1 y alineadas al 100 % con `data-model.md`.

---

## Caso 1 (Llave compuesta · 1FN, 2FN y 3FN): Registro plano de ocupaciones y contactos (`04-people-service`)

### 1.1 Estado inicial — `0FN` (antes de normalizar)

En una captura plana de residentes/comerciantes y las unidades que ocupan (extensión del esquema inicial de `people_db` donde un titular podía registrar varios teléfonos de contacto y múltiples ocupaciones históricas), se parte de la siguiente relación sin normalizar:

`person_occupancies_raw(person_id, unit_id, start_date, first_name, last_name, document_type, document_number, email, person_type, person_status, phones, occupancy_type, occupancy_status, end_date)`

**Ejemplo de filas problemáticas en `0FN`:**

| person_id | unit_id | start_date | first_name | document_number | phones | occupancy_type | occupancy_status |
|---|---|---|---|---|---|---|---|
| `p-001` | `u-301` | `2025-01-15` | Laura | `1000123456` | `3001112233; 3109998877` | `OWNER` | `ACTIVE` |
| `p-001` | `u-L05` | `2025-06-01` | Laura | `1000123456` | `3001112233; 3109998877` | `TENANT` | `ACTIVE` |

**Llave primaria compuesta candidata:** `(person_id, unit_id, start_date)`.

### 1.2 Dependencias funcionales identificadas

- **Multivaluada (viola 1FN):**
  - `person_id →→ phones` *(varios números telefónicos concatenados con `;` en una sola celda)*.
- **Parciales sobre la llave compuesta `(person_id, unit_id, start_date)` (violan 2FN):**
  - `person_id → first_name, last_name, document_type, document_number, email, person_type, person_status`
- **Completa sobre la llave compuesta (se mantiene en ocupaciones):**
  - `(person_id, unit_id, start_date) → occupancy_type, occupancy_status, end_date`
- **Transitiva potencial controlada (3FN + `ADR-004`):**
  - `document_number → person_id` *(clave candidata alterna, controlada con `UNIQUE (document_number)` en `persons`)*.
  - Cualquier atributo físico de la unidad (`unit_number`, `unit_type`) dependería solo de `unit_id` (parcial/transitiva) y además pertenece a `03-units-service`, por lo que **no** se almacena en `people_db`.

### 1.3 Paso a paso `0FN → 1FN → 2FN → 3FN`

1. **Paso `0FN → 1FN` (eliminar celdas multivaluadas):**
   - **Problema:** la columna `phones` almacena múltiples números separados por `;` (`3001112233; 3109998877`), rompiendo la atomicidad.
   - **Acción:** se extrae el atributo multivaluado a la tabla hija `person_phones` con una fila por número y FK hacia la persona.
   - **Estado en 1FN:**
     - `person_phones(id PK, person_id FK, phone_number, phone_type, is_primary)`
     - `person_occupancies_1fn(person_id, unit_id, start_date, first_name, last_name, document_type, document_number, email, person_type, person_status, occupancy_type, occupancy_status, end_date)` con PK compuesta `(person_id, unit_id, start_date)`.

2. **Paso `1FN → 2FN` (eliminar dependencias parciales):**
   - **Problema:** `first_name`, `last_name`, `document_type`, `document_number`, `email`, `person_type` y `person_status` dependen únicamente de `person_id` (una parte de la llave compuesta `(person_id, unit_id, start_date)`), causando redundancia cada vez que una persona ocupa más de una unidad o renueva contrato.
   - **Acción:** se extraen todos los atributos propios de la persona a `persons`, dejando en `unit_occupancies` solo los atributos que dependen de la combinación completa `(person_id, unit_id, start_date)` (adoptando PK subrogada `id CHAR(36)` conforme a `R4` más `UNIQUE (person_id, unit_id, start_date)`).
   - **Estado en 2FN:**
     - `persons(id PK, first_name, last_name, document_type, document_number, email, person_type, status)`
     - `person_phones(id PK, person_id FK, phone_number, phone_type, is_primary)`
     - `unit_occupancies(id PK, person_id FK, unit_id [ref externa sin FK], occupancy_type, status, start_date, end_date)` con `UNIQUE (person_id, unit_id, start_date)`.

3. **Paso `2FN → 3FN` (verificar ausencia de dependencias transitivas):**
   - En `persons`: todos los atributos no clave dependen directa y únicamente de `id` (sin atributos derivados ni dependencias entre columnas no clave).
   - En `person_phones`: `phone_number`, `phone_type` e `is_primary` dependen únicamente de `id`.
   - En `unit_occupancies`: `occupancy_type`, `status` y `end_date` dependen únicamente de `id` (y de la clave alterna `(person_id, unit_id, start_date)`). No se duplican datos de `units` (evitando dependencia transitiva vía `unit_id`).
   - Se agregan los campos estándar de auditoría (`created_at`, `updated_at`, `created_by`, `updated_by`, `deleted_at`) según `R6`.

**Resultado final en 3FN (coincide 100 % con `data-model.md`):**
- `persons(id PK, first_name, last_name, document_type, document_number UQ, email UQ, person_type, status, created_at, updated_at, created_by, updated_by, deleted_at)`
- `person_phones(id PK, person_id FK, phone_number, phone_type, is_primary, created_at, updated_at, created_by, updated_by, deleted_at)`
- `unit_occupancies(id PK, person_id FK, unit_id [ref externa sin FK], occupancy_type, status, start_date, end_date, created_at, updated_at, created_by, updated_by, deleted_at)`

---

## Caso 2 (Dependencia transitiva y separación de subtipo · 1FN, 2FN y 3FN): Unidades y perfiles comerciales (`03-units-service`)

### 2.1 Estado inicial — `0FN` (antes de normalizar, proveniente de la migración inicial de Fase 1)

En la primera versión operativa (`V1__init_units.sql` de Fase 1), los datos del establecimiento comercial estaban incrustados dentro de la misma tabla `units`, con el horario almacenado como cadena compuesta:

`units_raw(id, unit_number, block_tower, unit_type, status, establishment_code, business_name, business_type, opening_hours)`

**Ejemplo de filas problemáticas en `0FN`:**

| id | unit_number | unit_type | status | establishment_code | business_name | business_type | opening_hours |
|---|---|---|---|---|---|---|---|
| `u-301` | `Apto 301` | `RESIDENTIAL` | `OCCUPIED` | `NULL` | `NULL` | `NULL` | `NULL` |
| `u-L05` | `Local 5` | `COMMERCIAL` | `OCCUPIED` | `EST-05` | `Panadería El Sol` | `Panadería` | `07:00 - 20:00` |

**Llave primaria:** `id` (simple).

### 2.2 Dependencias funcionales identificadas

- **No atómica (viola 1FN):**
  - `opening_hours` combina en una sola cadena de texto la hora de apertura y la hora de cierre (`"07:00 - 20:00"`), impidiendo validar reglas como `closing_time > opening_time`.
- **Directas sobre `id` (cumplen 2FN por llave simple):**
  - `id → unit_number, block_tower, unit_type, status`
  - `id → establishment_code` *(solo si `unit_type = 'COMMERCIAL'`)*
- **Transitiva (viola 3FN):**
  - `id → establishment_code → business_name, business_type, opening_time, closing_time`
  - Los atributos del comercio (`business_name`, `business_type`, `opening_time`, `closing_time`) dependen del establecimiento comercial (no de la unidad residencial) y generan `NULL` masivos en todas las unidades de tipo `RESIDENTIAL`, además de anomalías de actualización si cambia el negocio que opera en el local.

### 2.3 Paso a paso `0FN → 1FN → 2FN → 3FN`

1. **Paso `0FN → 1FN` (volver atómico el horario comercial):**
   - **Problema:** `opening_hours VARCHAR(100)` junta dos valores temporales distintos en un texto libre.
   - **Acción:** se descompone en dos columnas atómicas tipadas: `opening_time TIME` y `closing_time TIME`, habilitando `CHECK (closing_time > opening_time)`.
   - **Estado en 1FN:**
     - `units_1fn(id PK, unit_number, block_tower, unit_type, status, establishment_code, business_name, business_type, opening_time, closing_time)`

2. **Paso `1FN → 2FN` (verificar llave primaria):**
   - Como `id` es una llave primaria simple (una sola columna), no existen dependencias parciales; la tabla ya cumple 2FN.

3. **Paso `2FN → 3FN` (eliminar dependencia transitiva del establecimiento comercial):**
   - **Problema:** existe la dependencia transitiva `id → establishment_code → (business_name, business_type, opening_time, closing_time)`, y el 100 % de las unidades residenciales almacenan `NULL` en esas columnas.
   - **Acción:** se extrae la entidad `commercial_establishments` con su propia PK `id CHAR(36)` y una llave foránea interna `unit_id` con restricción `UNIQUE` (garantizando relación 1:1 estricta con `units` según `FR04` / `BR-04`), eliminando los campos comerciales de `units`.
   - Se incorporan los campos de auditoría y borrado lógico (`created_at`, `updated_at`, `created_by`, `updated_by`, `deleted_at`) según `R6`.

**Resultado final en 3FN (coincide 100 % con `data-model.md`):**
- `units(id PK, unit_number UQ, block_tower, unit_type, status, created_at, updated_at, created_by, updated_by, deleted_at)`
- `commercial_establishments(id PK, unit_id FK/UQ, business_name, business_type, opening_time, closing_time, created_at, updated_at, created_by, updated_by, deleted_at)`

---

## Declaración de desnormalización controlada

- **No** se aplican desnormalizaciones sobre las tablas de dominio (`units`, `commercial_establishments`, `persons`, `person_phones`, `unit_occupancies`): todas permanecen estrictamente en **3FN**.
- Únicamente la tabla de infraestructura `outbox` almacena `payload JSON` con la fotografía inmutable del evento de dominio al instante de ocurrir (patrón *Transactional Outbox*, `ADR-005`), lo cual está justificado porque un evento publicado es un hecho histórico inmutable que los consumidores deben recibir tal como se produjo.
