# Modelo de Datos — `09-access-control-service` (`access_control_db`)

> **Microservicio:** `09-access-control-service` (`resi-complex-access-control-service`)  
> **Responsable:** `@julianlp-hub`  
> **Motor:** MySQL 8.0 (`InnoDB`, `utf8mb4`, `utf8mb4_unicode_ci`)  
> **Guía:** G1 · RAP 593101 (Modelo de datos del software)

---

## 1. Modelo conceptual (M1)

### 1.1 Alcance y entidades del servicio

`09-access-control-service` es la autoridad de portería y control de acceso físico del conjunto residencial mixto `resi-complex`. Administra el ingreso y salida de visitantes (`FR12`, `FR14`), el registro opcional de sus vehículos (`FR13`), las preautorizaciones previas creadas por residentes (`FR22`), las zonas físicas autorizadas para cada visita (`FR12`) y la recepción/entrega de correspondencia con verificación por PIN de 4 dígitos (`FR15`, `FR16`).

Las entidades de otros microservicios (`UNIT_REF_03`, `USER_REF_02`, `PERSON_REF_04`) se modelan únicamente como **referencias externas** (no son propiedad de este servicio y sus atributos no se duplican aquí).

### 1.2 Diagrama conceptual (Mermaid)

```mermaid
erDiagram
    VISITOR_PREAUTHORIZATION ||--o{ VISIT : "origina (0,1)-(0,N)"
    VISIT ||--o| VISITOR_VEHICLE : "ingresa_con (1,1)-(0,1)"
    VISIT }|--|{ ACCESS_ZONE : "autoriza_acceso_a (1,N)-(0,N)"
    UNIT_REF_03 ||--o{ VISIT : "recibe (1,1)-(0,N)"
    UNIT_REF_03 ||--o{ VISITOR_PREAUTHORIZATION : "pertenece_a (1,1)-(0,N)"
    UNIT_REF_03 ||--o{ CORRESPONDENCE : "destinataria_de (1,1)-(0,N)"
    USER_REF_02 ||--o{ VISIT : "registra_guardia (1,1)-(0,N)"
    USER_REF_02 ||--o{ CORRESPONDENCE : "recibe_guardia (1,1)-(0,N)"
    PERSON_REF_04 ||--o{ VISITOR_PREAUTHORIZATION : "autoriza_residente (1,1)-(0,N)"
    PERSON_REF_04 ||--o{ CORRESPONDENCE : "reclama_residente (0,1)-(0,N)"

    VISIT {
        uuid id PK
        string visitor_name
        string document_number
        string visitor_type
        datetime entry_at
        datetime exit_at
        string status
    }

    VISITOR_VEHICLE {
        uuid id PK
        string plate_number UK
        string vehicle_type
        string color
    }

    VISITOR_PREAUTHORIZATION {
        uuid id PK
        string visitor_name
        string visitor_doc_id
        string expected_plate
        date valid_date
        string status
    }

    ACCESS_ZONE {
        uuid id PK
        string zone_code UK
        string name
        string zone_type
        boolean requires_escort
    }

    CORRESPONDENCE {
        uuid id PK
        string recipient_name
        string package_type
        string courier_name
        string description
        string pickup_pin_hash
        string status
        datetime received_at
        datetime delivered_at
    }
```

### 1.3 Traza de entidades a requisitos del análisis

| Entidad | Identificador | Requisito(s) | Tipo / Propiedad |
|---|---|---|---|
| `VISIT` | `id` (`UUID`) | `FR12`, `FR14`, `BR-13` | Propia (`09-access-control-service`) |
| `VISITOR_VEHICLE` | `id` (`UUID`) | `FR13` | Propia (`09-access-control-service`) |
| `VISITOR_PREAUTHORIZATION` | `id` (`UUID`) | `FR22`, `BR-07` | Propia (`09-access-control-service`) |
| `ACCESS_ZONE` | `id` (`UUID`) / `zone_code` | `FR12`, `BR-13` | Propia (`09-access-control-service`) |
| `CORRESPONDENCE` | `id` (`UUID`) | `FR15`, `FR16`, `BR-14` | Propia (`09-access-control-service`) |
| `UNIT_REF_03` | `unit_id` | `FR12`, `FR15`, `FR22` | **Referencia externa** — dueño: `03-units-service` |
| `USER_REF_02` | `logged_by` | `FR12`, `FR15` | **Referencia externa** — dueño: `02-auth-service` (`SECURITY_GUARD`) |
| `PERSON_REF_04` | `authorized_by`, `delivered_to` | `FR16`, `FR22` | **Referencia externa** — dueño: `04-people-service` |

**Tipo de base de datos seleccionado:** **Relacional (MySQL 8.0, motor InnoDB)**. El control de acceso y correspondencia requiere transacciones ACID (por ejemplo, registrar una visita junto con su vehículo y zonas autorizadas o actualizar el estado de una preautorización al consumirla), integridad referencial estricta entre sus tablas propias y restricciones `CHECK` sobre estados, fechas y PIN de entrega.

---

## 2. Reglas de transformación aplicadas (M2)

| # | Regla de transformación | Dónde se aplicó | Resultado en el modelo lógico |
|---|---|---|---|
| 1 | **Entidad propia → tabla relacional** con PK `CHAR(36)` (`UUID`) | `VISIT`, `VISITOR_VEHICLE`, `VISITOR_PREAUTHORIZATION`, `ACCESS_ZONE`, `CORRESPONDENCE` | Tablas `visits`, `visitor_vehicles`, `visitor_preauthorizations`, `access_zones` y `correspondence` con `id CHAR(36) PRIMARY KEY` |
| 2 | **Relación N:M → tabla intermedia con PK compuesta** | `VISIT` autoriza acceso a `ACCESS_ZONE` | Tabla asociativa `visit_access_zones(visit_id, zone_id, granted_at, ...)` con `PRIMARY KEY (visit_id, zone_id)` y dos FK internas |
| 3 | **Relación 1:1 (0..1) → FK con `UNIQUE` en la tabla dependiente** | `VISIT` ingresa con `VISITOR_VEHICLE` | Columna `visitor_vehicles.visit_id CHAR(36) NOT NULL UNIQUE` con `fk_visitor_vehicles_visits` (`ON DELETE CASCADE`) |
| 4 | **Relación 1:N opcional → FK nullable en el lado «muchos»** | `VISITOR_PREAUTHORIZATION` origina `VISIT` | Columna `visits.preauthorization_id CHAR(36) NULL` con `fk_visits_visitor_preauthorizations` (`ON DELETE SET NULL`) |
| 5 | **Referencia a entidad de otro microservicio → columna `<entidad>_id` sin FK SQL** | `UNIT_REF_03`, `USER_REF_02`, `PERSON_REF_04` | Columnas `unit_id`, `logged_by`, `authorized_by` y `delivered_to` (`CHAR(36)`) sin `FOREIGN KEY`, validadas por API REST / eventos RabbitMQ |
| 6 | **Auditoría y borrado lógico del equipo (`R6`) → columnas transversales** | Todas las tablas propias del servicio | Inclusión de `created_at`, `updated_at`, `created_by`, `updated_by` y `deleted_at` en el 100 % de las tablas |

---

## 3. Modelo lógico relacional (M2)

Convenciones aplicadas según `06-data/modeling-conventions.md`: tablas en plural y `snake_case`, identificador `UUID` (`CHAR(36)`), fechas en `TIMESTAMP` UTC, auditoría y borrado lógico en todas las tablas, y cero llaves foráneas hacia otros microservicios. *(En el diagrama Mermaid se omiten las 5 columnas repetitivas de auditoría en las tablas secundarias para mantener legibilidad; todas están declaradas en las especificaciones de la sección 3.2).*

### 3.1 Diagrama lógico relacional (Mermaid)

```mermaid
erDiagram
    visitor_preauthorizations ||--o{ visits : "preauthorization_id"
    visits ||--o| visitor_vehicles : "visit_id"
    visits ||--|{ visit_access_zones : "visit_id"
    access_zones ||--o{ visit_access_zones : "zone_id"

    visits {
        char36 id PK
        char36 unit_id "ref 03-units-service, sin FK"
        char36 preauthorization_id FK
        char36 logged_by "ref 02-auth-service, sin FK"
        varchar visitor_name
        varchar document_number
        varchar visitor_type
        timestamp entry_at
        timestamp exit_at
        varchar status
        timestamp created_at
        timestamp updated_at
        char36 created_by
        char36 updated_by
        timestamp deleted_at
    }

    visitor_vehicles {
        char36 id PK
        char36 visit_id FK, UK
        varchar plate_number
        varchar vehicle_type
        varchar color
        timestamp deleted_at
    }

    visitor_preauthorizations {
        char36 id PK
        char36 unit_id "ref 03-units-service, sin FK"
        char36 authorized_by "ref 04-people-service, sin FK"
        varchar visitor_name
        varchar visitor_doc_id
        varchar expected_plate
        date valid_date
        varchar status
        timestamp deleted_at
    }

    access_zones {
        char36 id PK
        varchar zone_code UK
        varchar name
        varchar zone_type
        boolean requires_escort
        timestamp deleted_at
    }

    visit_access_zones {
        char36 visit_id PK, FK
        char36 zone_id PK, FK
        timestamp granted_at
        varchar notes
        timestamp deleted_at
    }

    correspondence {
        char36 id PK
        char36 unit_id "ref 03-units-service, sin FK"
        char36 logged_by "ref 02-auth-service, sin FK"
        char36 delivered_to "ref 04-people-service, sin FK"
        varchar recipient_name
        varchar package_type
        varchar courier_name
        varchar description
        varchar pickup_pin_hash
        varchar status
        timestamp received_at
        timestamp delivered_at
        timestamp deleted_at
    }
```

### 3.2 Especificación detallada de tablas

#### Tabla 1: `visits`

Registra cada ingreso físico de un visitante en portería y su marca de salida (`FR12`, `FR14`, `BR-13`).

| Campo | Tipo | Nulo | Descripción | Restricciones |
|---|---|---|---|---|
| `id` | `CHAR(36)` | No | Identificador único UUID de la visita | `PRIMARY KEY (pk_visits)` |
| `unit_id` | `CHAR(36)` | No | Unidad destino del visitante | Ref. externa a `03-units-service` (sin FK; validado por API REST / evento `units.unit.registered`) |
| `preauthorization_id` | `CHAR(36)` | Sí | Preautorización que originó la visita (si aplica) | `FK → visitor_preauthorizations(id) ON DELETE SET NULL` (`fk_visits_visitor_preauthorizations`) |
| `logged_by` | `CHAR(36)` | No | Guardia que registró el ingreso | Ref. externa a `02-auth-service` (sin FK; claim `X-User-Id` vía Gateway) |
| `visitor_name` | `VARCHAR(150)` | No | Nombre completo del visitante | Dato personal |
| `document_number` | `VARCHAR(30)` | No | Número de documento de identidad | Dato personal |
| `visitor_type` | `VARCHAR(20)` | No | Clasificación del visitante (`BR-13`) | `CHECK (visitor_type IN ('PERSONAL','COMMERCIAL_CLIENT'))` (`chk_visits_visitor_type`) |
| `entry_at` | `TIMESTAMP` | No | Fecha y hora UTC de ingreso | `DEFAULT CURRENT_TIMESTAMP` |
| `exit_at` | `TIMESTAMP` | Sí | Fecha y hora UTC de salida (`NULL` mientras está activa) | `CHECK (exit_at IS NULL OR exit_at >= entry_at)` (`chk_visits_exit_at`) |
| `status` | `VARCHAR(20)` | No | Estado actual de la visita | `DEFAULT 'ACTIVE'`, `CHECK (status IN ('ACTIVE','COMPLETED'))` (`chk_visits_status`) |
| `created_at` | `TIMESTAMP` | No | Fecha de creación del registro (UTC) | `DEFAULT CURRENT_TIMESTAMP` |
| `updated_at` | `TIMESTAMP` | No | Fecha de última modificación (UTC) | `DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` |
| `created_by` | `CHAR(36)` | No | Usuario que creó el registro | Ref. externa a `02-auth-service` (sin FK) |
| `updated_by` | `CHAR(36)` | Sí | Usuario que realizó la última modificación | Ref. externa a `02-auth-service` (sin FK) |
| `deleted_at` | `TIMESTAMP` | Sí | Marca de borrado lógico (`NULL` = activo) | Borrado lógico (`R6`) |

#### Tabla 2: `visitor_vehicles`

Registra el vehículo opcional asociado a una visita (`FR13`). Relación 1:1 opcional con `visits`.

| Campo | Tipo | Nulo | Descripción | Restricciones |
|---|---|---|---|---|
| `id` | `CHAR(36)` | No | Identificador único UUID del registro vehicular | `PRIMARY KEY (pk_visitor_vehicles)` |
| `visit_id` | `CHAR(36)` | No | Visita a la que pertenece el vehículo | `UNIQUE (uq_visitor_vehicles_visit_id)`, `FK → visits(id) ON DELETE CASCADE` (`fk_visitor_vehicles_visits`) |
| `plate_number` | `VARCHAR(15)` | No | Placa del vehículo en mayúsculas | `CHECK (CHAR_LENGTH(plate_number) >= 5)` (`chk_visitor_vehicles_plate`) |
| `vehicle_type` | `VARCHAR(20)` | No | Tipo de vehículo ingresado | `CHECK (vehicle_type IN ('CAR','MOTORCYCLE','BICYCLE','TRUCK','OTHER'))` (`chk_visitor_vehicles_type`) |
| `color` | `VARCHAR(30)` | Sí | Color visible del vehículo | — |
| `created_at` | `TIMESTAMP` | No | Fecha de creación (UTC) | `DEFAULT CURRENT_TIMESTAMP` |
| `updated_at` | `TIMESTAMP` | No | Fecha de actualización (UTC) | `DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` |
| `created_by` | `CHAR(36)` | No | Usuario creador | Ref. externa a `02-auth-service` (sin FK) |
| `updated_by` | `CHAR(36)` | Sí | Usuario modificador | Ref. externa a `02-auth-service` (sin FK) |
| `deleted_at` | `TIMESTAMP` | Sí | Marca de borrado lógico (`NULL` = activo) | Borrado lógico (`R6`) |

#### Tabla 3: `visitor_preauthorizations`

Preautorizaciones registradas por residentes con ocupación activa (`FR22`, `BR-07`) para agilizar el ingreso en portería.

| Campo | Tipo | Nulo | Descripción | Restricciones |
|---|---|---|---|---|
| `id` | `CHAR(36)` | No | Identificador único UUID de la preautorización | `PRIMARY KEY (pk_visitor_preauthorizations)` |
| `unit_id` | `CHAR(36)` | No | Unidad que autoriza la visita | Ref. externa a `03-units-service` (sin FK; validado por API REST / evento) |
| `authorized_by` | `CHAR(36)` | No | Persona residente que emite la preautorización | Ref. externa a `04-people-service` (sin FK; validado por REST `:own` / `BR-07`) |
| `visitor_name` | `VARCHAR(150)` | No | Nombre del visitante esperado | Dato personal |
| `visitor_doc_id` | `VARCHAR(30)` | Sí | Documento esperado del visitante | Dato personal |
| `expected_plate` | `VARCHAR(15)` | Sí | Placa vehicular esperada (opcional) | — |
| `valid_date` | `DATE` | No | Fecha de vigencia de la preautorización | — |
| `status` | `VARCHAR(20)` | No | Estado del ciclo de vida | `DEFAULT 'PENDING'`, `CHECK (status IN ('PENDING','USED','EXPIRED','CANCELLED'))` (`chk_preauth_status`) |
| `created_at` | `TIMESTAMP` | No | Fecha de creación (UTC) | `DEFAULT CURRENT_TIMESTAMP` |
| `updated_at` | `TIMESTAMP` | No | Fecha de actualización (UTC) | `DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` |
| `created_by` | `CHAR(36)` | No | Usuario creador | Ref. externa a `02-auth-service` (sin FK) |
| `updated_by` | `CHAR(36)` | Sí | Usuario modificador | Ref. externa a `02-auth-service` (sin FK) |
| `deleted_at` | `TIMESTAMP` | Sí | Marca de borrado lógico (`NULL` = activo) | Borrado lógico (`R6`) |

#### Tabla 4: `access_zones`

Catálogo de zonas físicas del conjunto (torres residenciales, locales comerciales, parqueadero de visitantes, áreas comunes) controladas por portería (`FR12`, `BR-13`).

| Campo | Tipo | Nulo | Descripción | Restricciones |
|---|---|---|---|---|
| `id` | `CHAR(36)` | No | Identificador único UUID de la zona | `PRIMARY KEY (pk_access_zones)` |
| `zone_code` | `VARCHAR(20)` | No | Código único corto de zona (ej. `TORRE-A`, `COM-01`) | `UNIQUE (uq_access_zones_zone_code)` |
| `name` | `VARCHAR(80)` | No | Nombre descriptivo de la zona | — |
| `zone_type` | `VARCHAR(20)` | No | Clasificación de la zona | `CHECK (zone_type IN ('RESIDENTIAL','COMMERCIAL','COMMON_AREA','PARKING'))` (`chk_access_zones_type`) |
| `requires_escort` | `BOOLEAN` | No | Indica si la zona exige acompañamiento o confirmación previa | `DEFAULT FALSE` |
| `created_at` | `TIMESTAMP` | No | Fecha de creación (UTC) | `DEFAULT CURRENT_TIMESTAMP` |
| `updated_at` | `TIMESTAMP` | No | Fecha de actualización (UTC) | `DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` |
| `created_by` | `CHAR(36)` | No | Usuario creador | Ref. externa a `02-auth-service` (sin FK) |
| `updated_by` | `CHAR(36)` | Sí | Usuario modificador | Ref. externa a `02-auth-service` (sin FK) |
| `deleted_at` | `TIMESTAMP` | Sí | Marca de borrado lógico (`NULL` = activo) | Borrado lógico (`R6`) |

#### Tabla 5: `visit_access_zones`

Tabla intermedia que resuelve la relación N:M entre `visits` y `access_zones` (una visita puede tener permiso a varias zonas, y una zona recibe muchas visitas).

| Campo | Tipo | Nulo | Descripción | Restricciones |
|---|---|---|---|---|
| `visit_id` | `CHAR(36)` | No | Visita autorizada | `PK compuesta`, `FK → visits(id) ON DELETE CASCADE` (`fk_visit_access_zones_visits`) |
| `zone_id` | `CHAR(36)` | No | Zona física autorizada | `PK compuesta`, `FK → access_zones(id) ON DELETE RESTRICT` (`fk_visit_access_zones_access_zones`) |
| `granted_at` | `TIMESTAMP` | No | Instante UTC en que se otorgó el paso a la zona | `DEFAULT CURRENT_TIMESTAMP` |
| `notes` | `VARCHAR(200)` | Sí | Observaciones de portería sobre el acceso | — |
| `created_at` | `TIMESTAMP` | No | Fecha de creación (UTC) | `DEFAULT CURRENT_TIMESTAMP` |
| `updated_at` | `TIMESTAMP` | No | Fecha de actualización (UTC) | `DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` |
| `created_by` | `CHAR(36)` | No | Usuario creador | Ref. externa a `02-auth-service` (sin FK) |
| `updated_by` | `CHAR(36)` | Sí | Usuario modificador | Ref. externa a `02-auth-service` (sin FK) |
| `deleted_at` | `TIMESTAMP` | Sí | Marca de borrado lógico (`NULL` = activo) | Borrado lógico (`R6`) |

#### Tabla 6: `correspondence`

Registra sobres, paquetes y domicilios recibidos en portería y su entrega verificada mediante PIN de 4 dígitos (`FR15`, `FR16`, `BR-14`).

| Campo | Tipo | Nulo | Descripción | Restricciones |
|---|---|---|---|---|
| `id` | `CHAR(36)` | No | Identificador único UUID del paquete | `PRIMARY KEY (pk_correspondence)` |
| `unit_id` | `CHAR(36)` | No | Unidad destinataria del paquete | Ref. externa a `03-units-service` (sin FK; validado por API REST / evento) |
| `logged_by` | `CHAR(36)` | No | Guardia que recibió la correspondencia | Ref. externa a `02-auth-service` (sin FK; claim `X-User-Id`) |
| `delivered_to` | `CHAR(36)` | Sí | Persona que reclamó el paquete (`NULL` si pendiente) | Ref. externa a `04-people-service` (sin FK; validado por API REST) |
| `recipient_name` | `VARCHAR(150)` | No | Nombre del destinatario rotulado en el paquete | Dato personal |
| `package_type` | `VARCHAR(30)` | No | Tipo de correspondencia | `CHECK (package_type IN ('ENVELOPE','BOX','FOOD_DELIVERY','OTHER'))` (`chk_correspondence_package_type`) |
| `courier_name` | `VARCHAR(80)` | Sí | Empresa transportadora o mensajero (ej. Servientrega) | — |
| `description` | `VARCHAR(200)` | Sí | Descripción física breve del paquete | — |
| `pickup_pin_hash` | `VARCHAR(100)` | No | Hash con sal (BCrypt) del PIN de 4 dígitos de entrega (`BR-14`) | Nunca en texto plano; solo verificable al entregar |
| `status` | `VARCHAR(20)` | No | Estado de entrega | `DEFAULT 'PENDING_PICKUP'`, `CHECK (status IN ('PENDING_PICKUP','DELIVERED'))` (`chk_correspondence_status`) |
| `received_at` | `TIMESTAMP` | No | Fecha y hora UTC de recepción en portería | `DEFAULT CURRENT_TIMESTAMP` |
| `delivered_at` | `TIMESTAMP` | Sí | Fecha y hora UTC de entrega al destinatario | `CHECK (delivered_at IS NULL OR delivered_at >= received_at)` (`chk_correspondence_delivered_at`) |
| `created_at` | `TIMESTAMP` | No | Fecha de creación (UTC) | `DEFAULT CURRENT_TIMESTAMP` |
| `updated_at` | `TIMESTAMP` | No | Fecha de actualización (UTC) | `DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` |
| `created_by` | `CHAR(36)` | No | Usuario creador | Ref. externa a `02-auth-service` (sin FK) |
| `updated_by` | `CHAR(36)` | Sí | Usuario modificador | Ref. externa a `02-auth-service` (sin FK) |
| `deleted_at` | `TIMESTAMP` | Sí | Marca de borrado lógico (`NULL` = activo) | Borrado lógico (`R6`) |

### 3.3 Índices justificados

| Índice | Tabla | Columnas | Consulta concreta que lo justifica |
|---|---|---|---|
| `idx_visits_status_entry_at` | `visits` | `(status, entry_at)` | `GET /api/v1/visits/active`: listar visitantes actualmente dentro del conjunto ordenados por hora de ingreso |
| `idx_visits_unit_id` | `visits` | `(unit_id)` | Consultar historial de visitas recibidas por una unidad específica |
| `idx_visits_preauthorization_id` | `visits` | `(preauthorization_id)` | FK interna: verificar si una preautorización ya fue usada en una visita |
| `idx_visitor_vehicles_plate_number` | `visitor_vehicles` | `(plate_number)` | Búsqueda rápida por placa en la consola táctil de portería |
| `idx_preauth_unit_valid_status` | `visitor_preauthorizations` | `(unit_id, valid_date, status)` | Validar preautorizaciones `PENDING` vigentes del día al registrar un ingreso |
| `idx_correspondence_unit_status` | `correspondence` | `(unit_id, status)` | `GET /api/v1/correspondence?unitId=`: consultar paquetes `PENDING_PICKUP` de una unidad |
| `idx_visit_access_zones_zone_id` | `visit_access_zones` | `(zone_id)` | FK interna: auditar qué visitantes ingresaron a una zona específica (ej. zona comercial o torre) |

---

## 4. Verificación del estándar de nombrado y modelado (D2)

Verificación sobre el **100 % de las 6 tablas** (`visits`, `visitor_vehicles`, `visitor_preauthorizations`, `access_zones`, `visit_access_zones`, `correspondence`) contra las reglas oficiales de `06-data/modeling-conventions.md`:

| # | Regla del equipo (`06-data/modeling-conventions.md`) | Cumple en mis 6 tablas | Corrección realizada |
|---|---|---|---|
| **R1** | Tablas en plural, minúsculas y `snake_case`, sin prefijos (`tbl_`) ni acentos | Sí | Se mantuvo `correspondence` por ser sustantivo colectivo incontable en inglés y coincidir exactamente con `06-data/models.md` y `service-catalog.md`; el resto van en plural (`visits`, `visitor_vehicles`, `visitor_preauthorizations`, `access_zones`, `visit_access_zones`). |
| **R2** | Columnas en minúsculas y `snake_case`, sin abreviaturas opacas; booleanos claros | Sí | Se reemplazó `tracking_or_courier` del borrador inicial por `courier_name` y `description`, y se usó `requires_escort` (`BOOLEAN`) en `access_zones`. |
| **R3** | FK nombradas `<entidad_singular>_id` y restricción `fk_<tabla>_<referenciada>` con `ON DELETE`; prohibidas FK entre servicios | Sí | Todas las FK internas (`fk_visits_visitor_preauthorizations`, `fk_visitor_vehicles_visits`, `fk_visit_access_zones_visits`, `fk_visit_access_zones_access_zones`) tienen nombre explícito y acción `ON DELETE`. Ninguna FK apunta a otro microservicio. |
| **R4** | PK `id CHAR(36)` (`UUID`) en entidades propias; PK compuesta en tablas intermedias N:M | Sí | Se cambió `VARCHAR(36)` del borrador inicial a `CHAR(36)` en todas las PK/FK y se definió PK compuesta `(visit_id, zone_id)` en `visit_access_zones`. |
| **R5** | Fechas y horas en UTC con `TIMESTAMP` (o `DATE` cuando aplica) y sufijo `_at` / `_date`; nunca `VARCHAR` | Sí | Se estandarizaron `entry_at`, `exit_at`, `granted_at`, `received_at`, `delivered_at`, `created_at`, `updated_at`, `deleted_at` (`TIMESTAMP`) y `valid_date` (`DATE`). |
| **R6** | Auditoría (`created_at`, `updated_at`, `created_by`, `updated_by`) y borrado lógico (`deleted_at`) en el 100 % de tablas | Sí | Se agregaron `created_by` y `updated_by` (faltantes en el borrador inicial) en las 6 tablas del servicio. |
| **R7** | Índices nombrados `idx_<tabla>_<columna(s)>` sobre todas las FK internas y filtros frecuentes | Sí | Se renombraron índices abreviados (`idx_corr_status` → `idx_correspondence_unit_status`) y se documentaron 7 índices justificados. |
| **R8** | Restricciones `uq_<tabla>_<columna(s)>` y `chk_<tabla>_<regla>` con nombre explícito | Sí | Se nombraron todas las `UNIQUE` (`uq_visitor_vehicles_visit_id`, `uq_access_zones_zone_code`) y todas las `CHECK` (`chk_visits_*`, `chk_correspondence_*`, etc.). |
| **R9** | Referencias a otros servicios como `<entidad>_id CHAR(36)` sin FK SQL, documentando dueño y mecanismo | Sí | `unit_id` (`03-units-service`), `logged_by` (`02-auth-service`), `authorized_by` y `delivered_to` (`04-people-service`) documentadas sin FK y sincronizadas por REST/RabbitMQ. |

---

## 5. Selección del motor de base de datos (D3)

- **Motor y versión seleccionados:** **MySQL 8.0** (motor de almacenamiento `InnoDB`, juego de caracteres `utf8mb4`, colación `utf8mb4_unicode_ci`), coherente con `ADR-004` (`05-architecture`) y la guía oficial en `06-data/models.md`.
- **Condiciones concretas de `09-access-control-service` que lo justifican:**
  1. **Transacciones ACID multi-tabla:** el registro de ingreso en portería crea atómicamente una fila en `visits`, opcionalmente una en `visitor_vehicles`, las filas de zonas autorizadas en `visit_access_zones` y actualiza `visitor_preauthorizations.status = 'USED'` en una sola transacción todo-o-nada.
  2. **Integridad declarativa sobre reglas críticas de seguridad (`BR-13`, `BR-14`):** MySQL 8.0 aplica nativamente restricciones `CHECK` (validación de estados, `exit_at >= entry_at`, `delivered_at >= received_at`), `UNIQUE` (relación 1:1 de vehículo por visita y códigos de zona únicos) y llaves foráneas internas con acciones `ON DELETE`.
  3. **Patrón de consultas estructuradas e indexadas en consola táctil:** las consultas frecuentes filtran por `(status, entry_at)`, `(unit_id, status)` y `plate_number`, donde los índices B-Tree de `InnoDB` garantizan respuestas en milisegundos para la operación en portería.
  4. **Homogeneidad operativa del equipo (`resi-complex`):** los 9 microservicios con persistencia comparten MySQL 8.0 + Flyway + Spring Data JPA, reduciendo complejidad de operación, respaldo y monitoreo.
- **Alternativa descartada y razón:** **MongoDB (base documental)** — se descartó porque el dominio de control de acceso tiene un esquema altamente estructurado con relaciones explícitas (1:1 con vehículos, 1:N con preautorizaciones y N:M con zonas de acceso) e invariantes relacionales estrictas que en un motor documental exigirían duplicar validaciones en la aplicación y complicarían la auditoría transaccional.
