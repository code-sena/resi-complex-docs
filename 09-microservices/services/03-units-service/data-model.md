# Modelo de datos — `03-units-service` y `04-people-service` (`units_db`, `people_db`)

> **Responsable:** `@AlexandraVargass`  
> **Alcance (Rubricas_G1 §1.6 — Servicio pequeño):** `03-units-service` (`units_db`) + `04-people-service` (`people_db`)  
> **Tipo de base de datos:** Relacional · **Motor:** MySQL 8.0 (`ENGINE=InnoDB`, `utf8mb4_unicode_ci`)  
> **Arquitectura:** Base de datos por servicio (`ADR-004`) · Cero llaves foráneas entre microservicios  
> **Rama / PR:** `g1/03-units-service-AlexandraVargass` · PR `#27`

---

## M1. Modelo conceptual

### 1.1 Tipo de base de datos seleccionado
Se selecciona un modelo **relacional** (MySQL 8.0) porque ambos servicios gestionan el núcleo estructural del conjunto residencial mixto: inventario oficial de unidades físicas, perfiles comerciales 1:1, padrón de personas (Ley 1581) e historial formal de tenencia/ocupación, donde se exigen integridad referencial estricta dentro de cada servicio, unicidad garantizada y transacciones ACID junto al patrón *Transactional Outbox*.

### 1.2 Diagrama conceptual (Mermaid)

```mermaid
erDiagram
    %% ===== Entidades propias de 03-units-service (units_db) =====
    UNIT {
        CHAR_36 id PK "Identificador unico"
        VARCHAR_20 unit_number "Codigo visible (Apto 301, Local 5)"
        VARCHAR_50 block_tower "Torre o bloque"
        VARCHAR_20 unit_type "RESIDENTIAL o COMMERCIAL"
        VARCHAR_20 status "OCCUPIED, VACANT, INACTIVE"
    }

    COMMERCIAL_ESTABLISHMENT {
        CHAR_36 id PK "Identificador unico"
        VARCHAR_150 business_name "Nombre comercial"
        VARCHAR_100 business_type "Actividad economica"
        TIME opening_time "Hora de apertura"
        TIME closing_time "Hora de cierre"
    }

    %% ===== Entidades propias de 04-people-service (people_db) =====
    PERSON {
        CHAR_36 id PK "Identificador unico"
        VARCHAR_100 first_name "Nombres"
        VARCHAR_100 last_name "Apellidos"
        VARCHAR_20 document_type "CC, CE, NIT, PASSPORT"
        VARCHAR_50 document_number "Numero de documento unico"
        VARCHAR_255 email "Correo de contacto"
        VARCHAR_20 person_type "RESIDENT, COMMERCIAL_OWNER, COMMERCIAL_TENANT"
        VARCHAR_20 status "ACTIVE, INACTIVE"
    }

    PERSON_PHONE {
        CHAR_36 id PK "Identificador unico"
        VARCHAR_30 phone_number "Numero telefonico"
        VARCHAR_20 phone_type "MOBILE, LANDLINE, WHATSAPP"
        BOOLEAN is_primary "Telefono principal"
    }

    UNIT_OCCUPANCY {
        CHAR_36 id PK "Identificador unico"
        VARCHAR_20 occupancy_type "OWNER o TENANT"
        VARCHAR_20 status "ACTIVE o INACTIVE"
        DATE start_date "Inicio de ocupacion"
        DATE end_date "Fin de ocupacion (nullable)"
    }

    OUTBOX {
        CHAR_36 id PK "Identificador de evento"
        VARCHAR_100 event_type "Tipo de evento de dominio"
        VARCHAR_20 status "PENDING, PUBLISHED, FAILED"
    }

    %% ===== Referencias externas (otros servicios — SIN FK) =====
    USER_EXT["USER (Externo: 02-auth-service)"]
    BILLING_EXT["ADMINISTRATION_FEE (Externo: 06-billing-service)"]

    %% ===== Relaciones internas con cardinalidad minima y maxima =====
    UNIT ||--o| COMMERCIAL_ESTABLISHMENT : "tiene perfil comercial (0..1 a 1..1)"
    PERSON ||--|{ PERSON_PHONE : "registra telefonos (1..N a 1..1)"
    PERSON ||--o{ UNIT_OCCUPANCY : "mantiene ocupaciones (0..N a 1..1)"
    UNIT ||--o{ OUTBOX : "publica eventos (0..N a 1..1)"

    %% ===== Relaciones logicas externas (API REST / Eventos — sin FK SQL) =====
    UNIT ||..o{ UNIT_OCCUPANCY : "es ocupada en (0..N a 1..1 ref externa)"
    USER_EXT ||..o{ UNIT : "audita cambios (ref logica X-User-Id)"
    BILLING_EXT ||..o{ UNIT : "valida deuda BR-05 (REST)"
```

### 1.3 Catálogo de relaciones, cardinalidades y trazabilidad a requisitos

| Relación | Tipo | Cardinalidad (mín, máx) | Mecanismo | Regla / Requisito |
|---|---|---|---|---|
| `UNIT` — `COMMERCIAL_ESTABLISHMENT` | Interna (`units_db`) | `UNIT` tiene `(0,1)` establecimiento; `COMMERCIAL_ESTABLISHMENT` pertenece a `(1,1)` unidad | FK interna con `UNIQUE` (`1:1` estricta si `unit_type = 'COMMERCIAL'`) | `FR04`, `BR-04` |
| `PERSON` — `PERSON_PHONE` | Interna (`people_db`) | `PERSON` registra `(1,N)` teléfonos; `PERSON_PHONE` pertenece a `(1,1)` persona | FK interna (`1:N`, **resuelve atributo multivaluado declarado en 1FN**) | `FR21`, `HU-PPL-001` |
| `PERSON` — `UNIT_OCCUPANCY` | Interna (`people_db`) | `PERSON` tiene `(0,N)` ocupaciones históricas; `UNIT_OCCUPANCY` pertenece a `(1,1)` persona | FK interna (`1:N`) | `FR21`, `BR-07`, `HU-PPL-002` |
| `UNIT` — `UNIT_OCCUPANCY` | Externa entre servicios | `UNIT` tiene `(0,N)` ocupaciones; `UNIT_OCCUPANCY` refiere a `(1,1)` unidad | Referencia lógica `unit_id` **sin FK** (validada por REST `GET /api/v1/units/{id}` y eventos RabbitMQ) | `ADR-004`, `FR21`, `BR-07` |
| `USER_EXT` — entidades propias | Externa (`02-auth-service`) | `USER_EXT` audita `(0,N)` registros | Columnas `created_by` / `updated_by` **sin FK** (header `X-User-Id`) | `ADR-006`, `R6`, `R9` |
| `BILLING_EXT` — `UNIT` | Externa (`06-billing-service`) | Validación síncrona antes de borrado lógico | REST `GET /api/v1/billing/units/{id}/unpaid-fees` (`BR-05`) | `FR03`, `BR-05` |

### 1.4 Traza de entidades propias a requisitos

| Entidad | Servicio dueño | Requisitos / Historias de usuario | Reglas de negocio |
|---|---|---|---|
| `UNIT` (`units`) | `03-units-service` | `FR02` (registrar unidad), `FR03` (editar/baja lógica) | `BR-05` (bloqueo de baja si tiene cartera pendiente) |
| `COMMERCIAL_ESTABLISHMENT` (`commercial_establishments`) | `03-units-service` | `FR04` (perfil comercial 1:1) | `BR-04` (solo unidades `COMMERCIAL`) |
| `PERSON` (`persons`) | `04-people-service` | `FR21` (`HU-PPL-001` registrar residente/comerciante) | `BR-06` (entidad única con `person_type`), Ley 1581 |
| `PERSON_PHONE` (`person_phones`) | `04-people-service` | `FR21` (`HU-PPL-001` contacto múltiple del titular) | 1FN (atributo multivaluado normalizado en tabla aparte) |
| `UNIT_OCCUPANCY` (`unit_occupancies`) | `04-people-service` | `FR21` (`HU-PPL-001`, `HU-PPL-002` cierre de contrato) | `BR-07` (control de acceso `:own` por `status = 'ACTIVE'`) |
| `OUTBOX` (`outbox`) | `03-units-service` / `04-people-service` | `ADR-005` (publicación confiable de eventos) | Garantía *at-least-once* sin transacciones distribuidas 2PC |

---

## M2. Modelo lógico relacional

### 2.1 Diagrama lógico relacional (Mermaid `erDiagram`)

```mermaid
erDiagram
    units ||--o| commercial_establishments : "fk_commercial_establishments_units"
    persons ||--|{ person_phones : "fk_person_phones_persons"
    persons ||--o{ unit_occupancies : "fk_unit_occupancies_persons"

    units {
        CHAR_36 id PK
        VARCHAR_20 unit_number UK
        VARCHAR_50 block_tower
        VARCHAR_20 unit_type
        VARCHAR_20 status
        TIMESTAMP created_at
        TIMESTAMP updated_at
        CHAR_36 created_by
        CHAR_36 updated_by
        TIMESTAMP deleted_at
    }

    commercial_establishments {
        CHAR_36 id PK
        CHAR_36 unit_id FK, UK
        VARCHAR_150 business_name
        VARCHAR_100 business_type
        TIME opening_time
        TIME closing_time
        TIMESTAMP created_at
        TIMESTAMP updated_at
        CHAR_36 created_by
        CHAR_36 updated_by
        TIMESTAMP deleted_at
    }

    persons {
        CHAR_36 id PK
        VARCHAR_100 first_name
        VARCHAR_100 last_name
        VARCHAR_20 document_type
        VARCHAR_50 document_number UK
        VARCHAR_255 email
        VARCHAR_20 person_type
        VARCHAR_20 status
        TIMESTAMP created_at
        TIMESTAMP updated_at
        CHAR_36 created_by
        CHAR_36 updated_by
        TIMESTAMP deleted_at
    }

    person_phones {
        CHAR_36 id PK
        CHAR_36 person_id FK
        VARCHAR_30 phone_number
        VARCHAR_20 phone_type
        BOOLEAN is_primary
        TIMESTAMP created_at
        TIMESTAMP updated_at
        CHAR_36 created_by
        CHAR_36 updated_by
        TIMESTAMP deleted_at
    }

    unit_occupancies {
        CHAR_36 id PK
        CHAR_36 person_id FK
        CHAR_36 unit_id "Ref externa -> 03-units-service (sin FK)"
        VARCHAR_20 occupancy_type
        VARCHAR_20 status
        DATE start_date
        DATE end_date
        TIMESTAMP created_at
        TIMESTAMP updated_at
        CHAR_36 created_by
        CHAR_36 updated_by
        TIMESTAMP deleted_at
    }

    outbox {
        CHAR_36 id PK
        CHAR_36 event_id UK
        CHAR_36 aggregate_id
        VARCHAR_50 aggregate_type
        VARCHAR_100 event_type
        JSON payload
        VARCHAR_150 routing_key
        VARCHAR_20 status
        INT retry_count
        DATETIME_3 processed_at
        TIMESTAMP created_at
        TIMESTAMP updated_at
        CHAR_36 created_by
        CHAR_36 updated_by
        TIMESTAMP deleted_at
    }
```

### 2.2 Definición detallada de las 6 tablas

#### Tabla 1: `units` (`units_db` · `03-units-service`)

| Campo | Tipo | Nulo | Descripción | Restricciones |
|---|---|---|---|---|
| `id` | `CHAR(36)` | No | Identificador único UUID v4 de la unidad | `PRIMARY KEY (id)` |
| `unit_number` | `VARCHAR(20)` | No | Código visible único (ej. `Apto 301`, `Local 5`) | `CONSTRAINT uq_units_unit_number UNIQUE (unit_number)` |
| `block_tower` | `VARCHAR(50)` | Sí | Torre, bloque o zona comercial del conjunto | — |
| `unit_type` | `VARCHAR(20)` | No | Clasificador de negocio de la unidad | `CONSTRAINT chk_units_unit_type CHECK (unit_type IN ('RESIDENTIAL','COMMERCIAL'))` |
| `status` | `VARCHAR(20)` | No | Estado operativo actual de la unidad | `DEFAULT 'VACANT'`, `CONSTRAINT chk_units_status CHECK (status IN ('OCCUPIED','VACANT','INACTIVE'))` |
| `created_at` | `TIMESTAMP` | No | Fecha/hora UTC de creación | `DEFAULT CURRENT_TIMESTAMP` |
| `updated_at` | `TIMESTAMP` | No | Fecha/hora UTC de última modificación | `DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` |
| `created_by` | `CHAR(36)` | No | UUID del usuario creador *(ref externa `02-auth-service`, sin FK)* | — |
| `updated_by` | `CHAR(36)` | No | UUID del último usuario modificador *(ref externa `02-auth-service`, sin FK)* | — |
| `deleted_at` | `TIMESTAMP` | Sí | Marca de borrado lógico (`NULL` = activa) | — |

#### Tabla 2: `commercial_establishments` (`units_db` · `03-units-service`)

| Campo | Tipo | Nulo | Descripción | Restricciones |
|---|---|---|---|---|
| `id` | `CHAR(36)` | No | Identificador único UUID v4 del establecimiento | `PRIMARY KEY (id)` |
| `unit_id` | `CHAR(36)` | No | Unidad comercial asociada (relación 1:1 estricta) | `CONSTRAINT uq_commercial_establishments_unit_id UNIQUE (unit_id)`, `CONSTRAINT fk_commercial_establishments_units FOREIGN KEY (unit_id) REFERENCES units(id) ON DELETE RESTRICT ON UPDATE RESTRICT` |
| `business_name` | `VARCHAR(150)` | No | Razón social o nombre comercial del local | — |
| `business_type` | `VARCHAR(100)` | No | Actividad económica (ej. Farmacia, Panadería) | — |
| `opening_time` | `TIME` | No | Hora de apertura del establecimiento | — |
| `closing_time` | `TIME` | No | Hora de cierre del establecimiento | `CONSTRAINT chk_commercial_establishments_hours CHECK (closing_time > opening_time)` |
| `created_at` | `TIMESTAMP` | No | Fecha/hora UTC de creación | `DEFAULT CURRENT_TIMESTAMP` |
| `updated_at` | `TIMESTAMP` | No | Fecha/hora UTC de última modificación | `DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` |
| `created_by` | `CHAR(36)` | No | UUID del usuario creador *(ref externa `02-auth-service`, sin FK)* | — |
| `updated_by` | `CHAR(36)` | No | UUID del último usuario modificador *(ref externa `02-auth-service`, sin FK)* | — |
| `deleted_at` | `TIMESTAMP` | Sí | Marca de borrado lógico (`NULL` = activo) | — |

#### Tabla 3: `persons` (`people_db` · `04-people-service`)

| Campo | Tipo | Nulo | Descripción | Restricciones |
|---|---|---|---|---|
| `id` | `CHAR(36)` | No | Identificador único UUID v4 de la persona | `PRIMARY KEY (id)` |
| `first_name` | `VARCHAR(100)` | No | Nombres del titular (dato personal) | — |
| `last_name` | `VARCHAR(100)` | No | Apellidos del titular (dato personal) | — |
| `document_type` | `VARCHAR(20)` | No | Tipo de documento de identidad | `CONSTRAINT chk_persons_document_type CHECK (document_type IN ('CC','CE','NIT','PASSPORT'))` |
| `document_number` | `VARCHAR(50)` | No | Número de documento único (dato personal) | `CONSTRAINT uq_persons_document_number UNIQUE (document_number)` |
| `email` | `VARCHAR(255)` | No | Correo electrónico de contacto (dato personal) | `CONSTRAINT uq_persons_email UNIQUE (email)` |
| `person_type` | `VARCHAR(20)` | No | Perfil en el conjunto residencial mixto | `CONSTRAINT chk_persons_person_type CHECK (person_type IN ('RESIDENT','COMMERCIAL_OWNER','COMMERCIAL_TENANT'))` |
| `status` | `VARCHAR(20)` | No | Estado administrativo del perfil | `DEFAULT 'ACTIVE'`, `CONSTRAINT chk_persons_status CHECK (status IN ('ACTIVE','INACTIVE'))` |
| `created_at` | `TIMESTAMP` | No | Fecha/hora UTC de creación | `DEFAULT CURRENT_TIMESTAMP` |
| `updated_at` | `TIMESTAMP` | No | Fecha/hora UTC de última modificación | `DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` |
| `created_by` | `CHAR(36)` | No | UUID del usuario creador *(ref externa `02-auth-service`, sin FK)* | — |
| `updated_by` | `CHAR(36)` | No | UUID del último usuario modificador *(ref externa `02-auth-service`, sin FK)* | — |
| `deleted_at` | `TIMESTAMP` | Sí | Marca de borrado lógico (`NULL` = activa) | — |

#### Tabla 4: `person_phones` (`people_db` · `04-people-service`)

| Campo | Tipo | Nulo | Descripción | Restricciones |
|---|---|---|---|---|
| `id` | `CHAR(36)` | No | Identificador único UUID v4 del teléfono | `PRIMARY KEY (id)` |
| `person_id` | `CHAR(36)` | No | Persona titular del número telefónico | `CONSTRAINT fk_person_phones_persons FOREIGN KEY (person_id) REFERENCES persons(id) ON DELETE CASCADE ON UPDATE RESTRICT` |
| `phone_number` | `VARCHAR(30)` | No | Número telefónico en formato E.164 / local (dato personal) | `CONSTRAINT uq_person_phones_person_number UNIQUE (person_id, phone_number)` |
| `phone_type` | `VARCHAR(20)` | No | Clasificación del número de contacto | `DEFAULT 'MOBILE'`, `CONSTRAINT chk_person_phones_type CHECK (phone_type IN ('MOBILE','LANDLINE','WHATSAPP'))` |
| `is_primary` | `BOOLEAN` | No | Indica si es el número principal de contacto | `DEFAULT FALSE` |
| `created_at` | `TIMESTAMP` | No | Fecha/hora UTC de creación | `DEFAULT CURRENT_TIMESTAMP` |
| `updated_at` | `TIMESTAMP` | No | Fecha/hora UTC de última modificación | `DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` |
| `created_by` | `CHAR(36)` | No | UUID del usuario creador *(ref externa `02-auth-service`, sin FK)* | — |
| `updated_by` | `CHAR(36)` | No | UUID del último usuario modificador *(ref externa `02-auth-service`, sin FK)* | — |
| `deleted_at` | `TIMESTAMP` | Sí | Marca de borrado lógico (`NULL` = activo) | — |

#### Tabla 5: `unit_occupancies` (`people_db` · `04-people-service`)

| Campo | Tipo | Nulo | Descripción | Restricciones |
|---|---|---|---|---|
| `id` | `CHAR(36)` | No | Identificador único UUID v4 del registro de ocupación | `PRIMARY KEY (id)` |
| `person_id` | `CHAR(36)` | No | Persona ocupante o propietaria | `CONSTRAINT fk_unit_occupancies_persons FOREIGN KEY (person_id) REFERENCES persons(id) ON DELETE RESTRICT ON UPDATE RESTRICT` |
| `unit_id` | `CHAR(36)` | No | Identificador lógico de la unidad *(ref externa `03-units-service`, **sin FK**, validada por REST/eventos)* | `CONSTRAINT uq_unit_occupancies_person_unit_start UNIQUE (person_id, unit_id, start_date)` |
| `occupancy_type` | `VARCHAR(20)` | No | Vínculo jurídico con la unidad | `CONSTRAINT chk_unit_occupancies_type CHECK (occupancy_type IN ('OWNER','TENANT'))` |
| `status` | `VARCHAR(20)` | No | Vigencia actual de la ocupación (`BR-07`) | `DEFAULT 'ACTIVE'`, `CONSTRAINT chk_unit_occupancies_status CHECK (status IN ('ACTIVE','INACTIVE'))` |
| `start_date` | `DATE` | No | Fecha de inicio de ocupación/contrato | — |
| `end_date` | `DATE` | Sí | Fecha de finalización (`NULL` mientras esté vigente) | `CONSTRAINT chk_unit_occupancies_dates CHECK (end_date IS NULL OR end_date >= start_date)` |
| `created_at` | `TIMESTAMP` | No | Fecha/hora UTC de creación | `DEFAULT CURRENT_TIMESTAMP` |
| `updated_at` | `TIMESTAMP` | No | Fecha/hora UTC de última modificación | `DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` |
| `created_by` | `CHAR(36)` | No | UUID del usuario creador *(ref externa `02-auth-service`, sin FK)* | — |
| `updated_by` | `CHAR(36)` | No | UUID del último usuario modificador *(ref externa `02-auth-service`, sin FK)* | — |
| `deleted_at` | `TIMESTAMP` | Sí | Marca de borrado lógico (`NULL` = activo) | — |

#### Tabla 6: `outbox` (`units_db` y `people_db` — patrón Transactional Outbox)

| Campo | Tipo | Nulo | Descripción | Restricciones |
|---|---|---|---|---|
| `id` | `CHAR(36)` | No | Identificador único UUID v4 del registro outbox | `PRIMARY KEY (id)` |
| `event_id` | `CHAR(36)` | No | UUID de idempotencia del evento publicado en RabbitMQ | `CONSTRAINT uq_outbox_event_id UNIQUE (event_id)` |
| `aggregate_id` | `CHAR(36)` | No | UUID de la entidad raíz que originó el evento | — |
| `aggregate_type` | `VARCHAR(50)` | No | Nombre del agregado (`Unit`, `CommercialEstablishment`, `Person`, `UnitOccupancy`) | — |
| `event_type` | `VARCHAR(100)` | No | Evento (`UnitRegistered`, `UnitUpdated`, `PersonRegistered`, `OccupancyDeactivated`) | — |
| `payload` | `JSON` | No | Carga útil serializada del evento de dominio | — |
| `routing_key` | `VARCHAR(150)` | No | Clave de enrutamiento en `resicomplex.events` | — |
| `status` | `VARCHAR(20)` | No | Estado de despacho al broker | `DEFAULT 'PENDING'`, `CONSTRAINT chk_outbox_status CHECK (status IN ('PENDING','PUBLISHED','FAILED'))` |
| `retry_count` | `INT` | No | Contador de reintentos de publicación | `DEFAULT 0`, `CONSTRAINT chk_outbox_retry_count CHECK (retry_count >= 0)` |
| `processed_at` | `DATETIME(3)` | Sí | Marca temporal UTC de publicación exitosa | — |
| `created_at` | `TIMESTAMP` | No | Fecha/hora UTC de creación | `DEFAULT CURRENT_TIMESTAMP` |
| `updated_at` | `TIMESTAMP` | No | Fecha/hora UTC de última actualización | `DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` |
| `created_by` | `CHAR(36)` | No | UUID del usuario o proceso emisor *(ref externa `02-auth-service`, sin FK)* | — |
| `updated_by` | `CHAR(36)` | No | UUID del proceso/worker que actualizó el estado *(ref externa `02-auth-service`, sin FK)* | — |
| `deleted_at` | `TIMESTAMP` | Sí | Marca de archivado/borrado lógico (`NULL` = activo) | — |

### 2.3 Referencias externas (sin FK SQL)

| Tabla local | Columna | Servicio dueño | Mecanismo de validación / sincronización |
|---|---|---|---|
| `unit_occupancies` | `unit_id` | `03-units-service` (`units_db.units.id`) | Validación síncrona vía REST `GET /api/v1/units/{id}` al crear ocupación y eventos RabbitMQ `units.unit.registered` / `units.unit.updated` |
| Todas las 6 tablas | `created_by`, `updated_by` | `02-auth-service` (`iam_db.users.id`) | Identidad verificada e inyectada por `01-api-gateway` en el header `X-User-Id` (`ADR-006`) |
| `units` *(regla `BR-05`)* | Consulta previa a `deleted_at` | `06-billing-service` (`billing_db`) | Llamada REST síncrona para comprobar que no existan cuotas `PENDING` / `OVERDUE` antes de inactivar la unidad |

### 2.4 Índices justificados

| Índice | Tabla | Columnas | Consulta concreta que acelera |
|---|---|---|---|
| `idx_units_type_status` | `units` | `(unit_type, status)` | `GET /api/v1/units?type=COMMERCIAL&status=OCCUPIED` (facturación diferenciada `FR09` y anuncios segmentados `FR11`) |
| `idx_units_deleted_at` | `units` | `(deleted_at)` | Filtro `WHERE deleted_at IS NULL` presente en todos los listados activos |
| `idx_commercial_establishments_deleted_at` | `commercial_establishments` | `(deleted_at)` | Consulta de directorio comercial activo (`WHERE deleted_at IS NULL`) |
| `idx_persons_type_status` | `persons` | `(person_type, status)` | Filtro administrativo de residentes vs. comerciantes activos (`FR21`) |
| `idx_person_phones_person_id` | `person_phones` | `(person_id)` | FK interna: recuperación de todos los teléfonos de una persona en `GET /api/v1/persons/{id}` |
| `idx_unit_occupancies_unit_status` | `unit_occupancies` | `(unit_id, status)` | Verificación `:own` (`BR-07`) en `GET /api/v1/units/{unitId}/occupancies?status=ACTIVE` |
| `idx_unit_occupancies_person_status` | `unit_occupancies` | `(person_id, status)` | Consulta de unidades activas de una persona al autenticar permisos por unidad |
| `idx_outbox_status_created_at` | `outbox` | `(status, created_at)` | Polling ordenado del worker publicador: `WHERE status = 'PENDING' ORDER BY created_at ASC` |

### 2.5 Cuadro de reglas de transformación aplicadas (Conceptual → Lógico)

| # | Regla de transformación | Aplicación concreta en `03-units-service` y `04-people-service` |
|---|---|---|
| 1 | **Entidad fuerte → Tabla con PK UUID** | `UNIT`, `COMMERCIAL_ESTABLISHMENT`, `PERSON`, `UNIT_OCCUPANCY`, `PERSON_PHONE` y `OUTBOX` pasan a tablas plurales con `id CHAR(36) PRIMARY KEY`. |
| 2 | **Relación 1:1 opcional → FK + UNIQUE** | `UNIT (0..1)` — `COMMERCIAL_ESTABLISHMENT (1..1)` se implementa con `commercial_establishments.unit_id` como `FK` hacia `units(id)` (`ON DELETE RESTRICT`) más `UNIQUE (unit_id)` para impedir múltiples establecimientos por local. |
| 3 | **Atributo multivaluado → Tabla hija con FK (1FN)** | Los múltiples teléfonos de contacto de `PERSON` se extraen a `person_phones` con `fk_person_phones_persons` (`ON DELETE CASCADE`) y `UNIQUE (person_id, phone_number)`. |
| 4 | **Relación 1:N interna → FK en lado N** | `PERSON (1)` — `UNIT_OCCUPANCY (N)` coloca `person_id` en `unit_occupancies` con `fk_unit_occupancies_persons` (`ON DELETE RESTRICT`) para preservar historial de contratos. |
| 5 | **Relación entre microservicios → Referencia lógica sin FK** | `unit_occupancies.unit_id` (de `people_db` hacia `units_db`) y `created_by`/`updated_by` (hacia `iam_db`) se modelan como `CHAR(36)` sin `FOREIGN KEY`, manteniendo independencia de despliegue (`ADR-004`). |
| 6 | **Auditoría y borrado lógico transversales** | Se incorporan `created_at`, `updated_at`, `created_by`, `updated_by` y `deleted_at` en el 100 % de las 6 tablas, protegiendo trazabilidad histórica. |

---

## D2. Verificación del estándar de nombrado y modelado (`06-data/modeling-conventions.md`)

Se verifican las **9 reglas oficiales** del equipo sobre las 6 tablas (`units`, `commercial_establishments`, `persons`, `person_phones`, `unit_occupancies`, `outbox`):

| Regla | Qué exige el estándar | Resultado | Hallazgo y corrección aplicada |
|---|---|---|---|
| **R1 · Tablas** | Plural, minúsculas, `snake_case`, sin prefijos | Cumple | Se corrigió la tabla `person` (singular en borrador anterior) a `persons` para cumplir pluralidad al 100 %. |
| **R2 · Columnas** | Minúsculas, `snake_case`, descriptivas, booleanos `is_` | Cumple | Todas las columnas siguen `snake_case`; el booleano de `person_phones` se nombró `is_primary`. |
| **R3 · FKs internas** | `<singular>_id`, `fk_<tabla>_<ref>`, `ON DELETE` explícito, cero FKs externas | Cumple | Las 3 FKs internas tienen nombre y `ON DELETE` explícito (`RESTRICT` o `CASCADE`); ninguna cruza de servicio. |
| **R4 · Identificadores** | `id CHAR(36) NOT NULL PRIMARY KEY` | Cumple | Se estandarizó `VARCHAR(36)` de la migración inicial de Fase 1 a `CHAR(36)` en las 6 tablas. |
| **R5 · Fechas/horas** | `TIMESTAMP` UTC (o `DATETIME(3)` en outbox) con sufijo `_at` | Cumple | Todas las marcas usan `TIMESTAMP` UTC (`processed_at DATETIME(3)` en `outbox`), y `TIME`/`DATE` en horarios y contratos; cero `VARCHAR`. |
| **R6 · Auditoría y borrado lógico** | `created_at`, `updated_at`, `created_by`, `updated_by`, `deleted_at` | Cumple | Se agregaron `created_by` y `updated_by` (faltantes en borradores previos) y `deleted_at` en el 100 % de las 6 tablas. |
| **R7 · Índices** | Prefijo `idx_<tabla>_<col(s)>` en FKs y filtros frecuentes | Cumple | 8 índices nombrados con prefijo `idx_` cubriendo todas las FKs internas y filtros críticos (`:own`, `PENDING`). |
| **R8 · Restricciones** | Prefijos `uq_` y `chk_` con nombre explícito | Cumple | Todas las unicidades (`uq_`) y reglas de dominio (`chk_`) tienen nombre explícito. |
| **R9 · Referencias externas** | `<entidad>_id CHAR(36)` sin FK + dueño y mecanismo | Cumple | `unit_id`, `created_by` y `updated_by` están declaradas sin FK y documentadas en la sección 2.3. |

---

## D3. Selección y justificación del motor de base de datos

- **Motor y versión seleccionados:** **MySQL 8.0** (`ENGINE=InnoDB`, `DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci`).
- **Condiciones concretas de `03-units-service` y `04-people-service` que lo justifican:**
  1. **Integridad relacional estricta y restricciones nativas:** `commercial_establishments` exige cardinalidad 1:1 (`UNIQUE` + `FK`), `person_phones` exige 1:N en cascada y `unit_occupancies` exige `CHECK (end_date IS NULL OR end_date >= start_date)` y catálogos cerrados de estados (soportados de forma real desde MySQL 8.0.16+).
  2. **Transacciones ACID para consistencia con *Transactional Outbox*:** Al registrar una unidad (`FR02`) o desactivar una ocupación (`FR21`), el cambio en la tabla de dominio y la inserción del evento en `outbox` deben confirmarse en la **misma transacción atómica** para garantizar publicación confiable hacia RabbitMQ.
  3. **Patrón de consultas estructuradas de baja latencia:** El control de acceso `:own` (`BR-07`) ejecuta consultas por índices compuestos `(unit_id, status)` y `(person_id, status)` de forma constante; InnoDB con B-Tree resuelve estas búsquedas en sub-milisegundos.
  4. **Coherencia con el stack y ecosistema del proyecto (`ADR-004`):** Los repositorios reales `resi-complex-units-service` y `resi-complex-people-service` ya operan con Spring Boot 4.0.8, Spring Data JPA, `mysql-connector-j` y Flyway (`flyway-mysql`).
- **Alternativas descartadas:**
  - **MongoDB (documental):** descartado porque la estructura de unidades, ocupaciones y documentos de identidad es altamente estable y estructurada, y requiere restricciones `CHECK`, llaves foráneas internas y unicidad estricta sobre `unit_number` y `document_number` que un motor relacional garantiza nativamente.
  - **Redis (clave-valor en memoria):** descartado como almacén principal porque los datos maestros de unidades, contratos de ocupación y padrón de residentes requieren persistencia durable en disco, auditoría histórica y consultas relacionales por múltiples filtros.


---

## Schema migration

- **Herramienta:** Scripts SQL versionados ejecutados automáticamente por el contenedor oficial `mysql:8.0` al inicializar el volumen limpio (`/docker-entrypoint-initdb.d`), 100 % compatibles en nomenclatura y orden con **Flyway** (`flyway-mysql` en Spring Boot con `spring.jpa.hibernate.ddl-auto=validate`).
- **Ubicación:** `09-microservices/services/03-units-service/db/migrations/`
- **Convención de nombres:** `V<n>__<descripcion_en_snake_case>.sql`:
  - `V1__create_schema.sql` — Esquema `units_db` y las 6 tablas base con PK nombrada, `NOT NULL` y auditoría.
  - `V2__constraints_indexes.sql` — Llaves foráneas internas (`ON DELETE`), `UNIQUE`, `CHECK`, índices, vista `v_active_units_directory`, función `fn_active_occupants_by_unit` y disparadores `BEFORE UPDATE`.
  - `V3__security_roles.sql` — Roles de mínimo privilegio (`units_app_role`, `units_readonly_role`), `GRANT` por objeto y `REVOKE` explícito (sin contraseñas reales en el script).
  - `V4__seed.sql` — Datos ficticios de prueba (≥ 5 filas por tabla).
- **Regla de inmutabilidad:** Una migración ya aplicada en cualquier ambiente compartido **nunca se modifica ni se renombra**; cualquier ajuste o corrección posterior se publica en una migración nueva hacia adelante (`V5__...`).
- **Estrategia de reversión:**
  - En entorno local de desarrollo: `docker compose down -v` seguido de `docker compose up -d` para recrear el volumen limpio desde cero.
  - En ambientes compartidos o con datos reales: tomar primero copia de seguridad lógica verificada (`mysqldump --single-transaction --routines --triggers`) y aplicar una nueva migración compensatoria hacia adelante (`V5__revertir_cambio.sql`) que deshaga la alteración sin destruir historial.
