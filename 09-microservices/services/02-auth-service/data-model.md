# Modelo de Datos — `02-auth-service` (`iam_db`)

> **Responsable:** `@Trujillo7915` · **Ficha:** `3239188` · **Guía 1 (RAP 593101)**  
> **Motor:** MySQL 8.0 (`InnoDB`, `utf8mb4_unicode_ci`) — Base de datos dedicada según `ADR-004` (*Database per Service*).  
> **Tipo de identificador:** `UUID` (`CHAR(36)`), conforme a `06-data/modeling-conventions.md`.  
> **Fuente canónica sincronizada:** [`06-data/models.md`](../../../06-data/models.md) · [`06-data/data-dictionary.md`](../../../06-data/data-dictionary.md) · [`07-api/contracts/openapi/auth-service.yaml`](../../../07-api/contracts/openapi/auth-service.yaml).

---

## 1. Modelo conceptual (M1)

El servicio `02-auth-service` (`iam-service`) es la única autoridad de identidad, autenticación, control de acceso basado en roles (RBAC), sesiones rotativas y publicación transaccional de eventos de identidad en `resi-complex`. La entidad `PERSON_REF_04` pertenece a `04-people-service` y se modela exclusivamente como **referencia externa** (sin atributos propios ni llave foránea SQL).

```mermaid
erDiagram
    USER }o--|{ ROLE : "tiene asignado (1,N)-(0,N)"
    ROLE }o--|{ PERMISSION : "concede (1,N)-(0,N)"
    USER ||--o{ REFRESH_TOKEN : "genera y rota (1,1)-(0,N)"
    REFRESH_TOKEN |o--o| REFRESH_TOKEN : "reemplazado por (0,1)-(0,1)"
    USER ||--o{ OUTBOX_EVENT : "origina evento (1,1)-(0,N)"
    PERSON_REF_04 |o--o| USER : "vincula cuenta (0,1)-(0,1)"

    USER {
        uuid id PK
        string email UK
        string password_hash
        string status
        boolean email_verified
        int failed_attempts
        timestamp locked_until
    }
    ROLE {
        uuid id PK
        string code UK
        string name
        string description
        boolean is_system
    }
    PERMISSION {
        uuid id PK
        string code UK
        string resource
        string action
        string description
    }
    REFRESH_TOKEN {
        uuid id PK
        string token_hash UK
        uuid family_id
        boolean revoked
        string client_ip
        timestamp expires_at
    }
    OUTBOX_EVENT {
        uuid id PK
        uuid event_id UK
        string event_type
        string aggregate_type
        uuid aggregate_id
        json payload
        string routing_key
        string status
        int retry_count
        datetime occurred_at
    }
    PERSON_REF_04 {
        uuid person_id "Referencia externa -> 04-people-service"
    }
```

### Traza de entidades a requisitos y reglas de negocio

| Entidad | Identificador | Requisito / Historia / Regla | Propiedad y observación |
|---|---|---|---|
| `USER` | `id` (clave alternativa `email`) | `FR01`, `FR20`, `HU-IAM-001`, `HU-IAM-002`, `BR-01`, `BR-02` | **Propia (`02-auth-service`).** Almacena credenciales con hash BCrypt, estado de activación y control de bloqueo tras 5 intentos fallidos. |
| `ROLE` | `id` (clave alternativa `code`) | `FR01`, `FR20`, `00-governance/security-policy.md` | **Propia (`02-auth-service`).** Catálogo de los 5 roles canónicos (`ADMINISTRATOR`, `BOARD`, `PERSON`, `MAINTENANCE_STAFF`, `SECURITY_GUARD`). |
| `PERMISSION` | `id` (clave alternativa `code`) | `FR01`, `FR20`, `ADR-006` | **Propia (`02-auth-service`).** Permisos granulares `recurso:accion` embebidos en claims JWT y verificados por `api-gateway` y microservicios. |
| `REFRESH_TOKEN` | `id` (clave alternativa `token_hash`) | `FR01`, `BR-03`, `ADR-006` | **Propia (`02-auth-service`).** Tokens opacos rotativos de 7 días agrupados por `family_id` para revocación inmediata ante reúso. |
| `OUTBOX_EVENT` | `id` (clave alternativa `event_id`) | `FR01`, `FR20`, `ADR-005` | **Propia (`02-auth-service`).** Patrón *Transactional Outbox* para garantizar publicación atómica de `UserRegistered` y `UserActivated` en RabbitMQ. |
| `PERSON_REF_04` | `person_id` | `FR01`, `FR02`, `FR20`, `ADR-004` | **Referencia externa** (dueño: `04-people-service`). No se modelan sus atributos personales (documento, teléfono, dirección) para cumplir aislamiento por servicio y Ley 1581. |

**Tipo de base de datos seleccionado:** **Relacional (SQL, ACID)** — MySQL 8.0 (`InnoDB`). Las operaciones de login, bloqueo por intentos fallidos (`BR-02`), rotación atómica de tokens con detección de reúso (`BR-03`), integridad referencial RBAC y escritura conjunta de usuario + evento en `outbox` (`ADR-005`) requieren transacciones ACID estrictas y restricciones declarativas en el motor.

---

## 2. Cuadro de reglas de transformación (M2)

| # | Regla de transformación aplicada | Dónde se aplicó en `02-auth-service` | Resultado en el modelo lógico relacional |
|---|---|---|---|
| 1 | **Relación N:M → tabla intermedia con PK compuesta** | `USER` tiene asignado `ROLE` `(1,N)-(0,N)` | Tabla `user_roles(user_id PK/FK, role_id PK/FK, assigned_at, auditoría)` con `PRIMARY KEY (user_id, role_id)`. |
| 2 | **Relación N:M → tabla intermedia con PK compuesta** | `ROLE` concede `PERMISSION` `(1,N)-(0,N)` | Tabla `role_permissions(role_id PK/FK, permission_id PK/FK, granted_at, auditoría)` con `PRIMARY KEY (role_id, permission_id)`. |
| 3 | **Relación 1:N → FK en el lado «muchos»** | `USER` genera y rota `REFRESH_TOKEN` `(1,1)-(0,N)` | Columna `refresh_tokens.user_id CHAR(36) NOT NULL` con `fk_refresh_tokens_users` (`ON DELETE CASCADE`). |
| 4 | **Relación unaria 0..1:0..1 → FK auto-referenciada anulable** | `REFRESH_TOKEN` reemplazado por `REFRESH_TOKEN` | Columna `refresh_tokens.replaced_by CHAR(36) NULL` con `fk_refresh_tokens_replaced_by` (`ON DELETE SET NULL`). |
| 5 | **Entidad de otro servicio → identificador lógico sin FK** | `PERSON_REF_04` vincula cuenta `USER` | Columna `users.person_id CHAR(36) NULL` con índice `idx_users_person_id` y `uq_users_person_id`, **sin `FOREIGN KEY` SQL**; validada vía API REST de `04-people-service` (`GET /api/v1/people/{id}`). |
| 6 | **Auditoría estándar y borrado lógico en el 100 % de las tablas** | Todas las entidades propias y tablas intermedias | Adición de `created_at`, `updated_at`, `created_by`, `updated_by` y `deleted_at` en las 7 tablas (`users`, `roles`, `permissions`, `user_roles`, `role_permissions`, `refresh_tokens`, `outbox`). |

---

## 3. Modelo lógico relacional (M2)

Todas las tablas pertenecen al esquema `iam_db` en MySQL 8.0 (`ENGINE=InnoDB`, `utf8mb4_unicode_ci`), usan identificadores `CHAR(36)` (UUID v4) y mantienen auditoría completa y borrado lógico (`deleted_at`). **No existe ninguna `FOREIGN KEY` hacia otro microservicio.**

```mermaid
erDiagram
    users ||--o{ user_roles : "asigna"
    roles ||--o{ user_roles : "pertenece"
    roles ||--o{ role_permissions : "contiene"
    permissions ||--o{ role_permissions : "otorga"
    users ||--o{ refresh_tokens : "mantiene sesion"
    refresh_tokens |o--o| refresh_tokens : "rota a"

    users {
        CHAR_36 id PK
        VARCHAR_255 email UK
        VARCHAR_255 password_hash
        CHAR_36 person_id UK "ref 04-people-service, sin FK"
        VARCHAR_20 status
        BOOLEAN email_verified
        INT failed_attempts
        TIMESTAMP locked_until
        TIMESTAMP created_at
        TIMESTAMP updated_at
        CHAR_36 created_by
        CHAR_36 updated_by
        TIMESTAMP deleted_at
    }
    roles {
        CHAR_36 id PK
        VARCHAR_30 code UK
        VARCHAR_80 name
        VARCHAR_255 description
        BOOLEAN is_system
        TIMESTAMP created_at
        TIMESTAMP updated_at
        CHAR_36 created_by
        CHAR_36 updated_by
        TIMESTAMP deleted_at
    }
    permissions {
        CHAR_36 id PK
        VARCHAR_80 code UK
        VARCHAR_40 resource
        VARCHAR_30 action
        VARCHAR_255 description
        TIMESTAMP created_at
        TIMESTAMP updated_at
        CHAR_36 created_by
        CHAR_36 updated_by
        TIMESTAMP deleted_at
    }
    user_roles {
        CHAR_36 user_id PK, FK
        CHAR_36 role_id PK, FK
        TIMESTAMP assigned_at
        TIMESTAMP created_at
        TIMESTAMP updated_at
        CHAR_36 created_by
        CHAR_36 updated_by
        TIMESTAMP deleted_at
    }
    role_permissions {
        CHAR_36 role_id PK, FK
        CHAR_36 permission_id PK, FK
        TIMESTAMP granted_at
        TIMESTAMP created_at
        TIMESTAMP updated_at
        CHAR_36 created_by
        CHAR_36 updated_by
        TIMESTAMP deleted_at
    }
    refresh_tokens {
        CHAR_36 id PK
        CHAR_36 user_id FK
        VARCHAR_255 token_hash UK
        CHAR_36 family_id
        BOOLEAN revoked
        CHAR_36 replaced_by FK
        VARCHAR_45 client_ip
        TIMESTAMP expires_at
        TIMESTAMP created_at
        TIMESTAMP updated_at
        CHAR_36 created_by
        CHAR_36 updated_by
        TIMESTAMP deleted_at
    }
    outbox {
        CHAR_36 id PK
        CHAR_36 event_id UK
        VARCHAR_100 event_type
        VARCHAR_100 aggregate_type
        CHAR_36 aggregate_id "ref logica local a entidad agregada"
        JSON payload
        VARCHAR_150 routing_key
        VARCHAR_20 status
        INT retry_count
        DATETIME_3 occurred_at
        TIMESTAMP created_at
        TIMESTAMP updated_at
        CHAR_36 created_by
        CHAR_36 updated_by
        TIMESTAMP deleted_at
    }
```

### Definición detallada de las 7 tablas

#### Tabla 1: `users`

| Campo | Tipo | Nulo | Descripción | Restricciones |
|---|---|---|---|---|
| `id` | `CHAR(36)` | No | Identificador único UUID v4 de la cuenta de usuario | `PRIMARY KEY (id)` (`pk_users`) |
| `email` | `VARCHAR(255)` | No | Correo electrónico normalizado en minúsculas usado para autenticación | `UNIQUE` (`uq_users_email`), `CHECK (email LIKE '%@%.%')` (`chk_users_email_format`) |
| `password_hash` | `VARCHAR(255)` | No | Hash BCrypt con sal (costo ≥ 12) de la contraseña; jamás texto plano | `CHECK (CHAR_LENGTH(password_hash) >= 60)` (`chk_users_password_hash_len`) |
| `person_id` | `CHAR(36)` | Sí | Referencia lógica a la persona dueña de la cuenta (`NULL` para cuentas internas sin ficha de residente) | `UNIQUE` (`uq_users_person_id`); **sin FK** (dueño: `04-people-service`, validación vía API REST `GET /api/v1/people/{id}`) |
| `status` | `VARCHAR(20)` | No | Estado del ciclo de vida de la cuenta | `DEFAULT 'PENDING_ACTIVATION'`, `CHECK (status IN ('PENDING_ACTIVATION','ACTIVE','INACTIVE','LOCKED'))` (`chk_users_status`) |
| `email_verified` | `BOOLEAN` | No | Indica si el correo de la cuenta fue verificado | `DEFAULT FALSE` |
| `failed_attempts` | `INT` | No | Contador de intentos consecutivos fallidos de login (`BR-02`) | `DEFAULT 0`, `CHECK (failed_attempts BETWEEN 0 AND 10)` (`chk_users_failed_attempts`) |
| `locked_until` | `TIMESTAMP` | Sí | Marca temporal UTC hasta la cual la cuenta permanece bloqueada | `NULL` cuando no existe bloqueo vigente |
| `created_at` | `TIMESTAMP` | No | Fecha y hora UTC de creación del registro | `DEFAULT CURRENT_TIMESTAMP` |
| `updated_at` | `TIMESTAMP` | No | Fecha y hora UTC de última actualización | `DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` |
| `created_by` | `CHAR(36)` | Sí | UUID del actor que creó la cuenta (`NULL` en autorregistro o semilla) | Referencia lógica a `users.id` |
| `updated_by` | `CHAR(36)` | Sí | UUID del último actor que modificó la cuenta | Referencia lógica a `users.id` |
| `deleted_at` | `TIMESTAMP` | Sí | Marca de borrado lógico UTC | `NULL` = registro activo |

#### Tabla 2: `roles`

| Campo | Tipo | Nulo | Descripción | Restricciones |
|---|---|---|---|---|
| `id` | `CHAR(36)` | No | Identificador único UUID v4 del rol RBAC | `PRIMARY KEY (id)` (`pk_roles`) |
| `code` | `VARCHAR(30)` | No | Código canónico del rol en el sistema | `UNIQUE` (`uq_roles_code`), `CHECK (code IN ('ADMINISTRATOR','BOARD','PERSON','MAINTENANCE_STAFF','SECURITY_GUARD'))` (`chk_roles_code`) |
| `name` | `VARCHAR(80)` | No | Nombre legible del rol | `NOT NULL` |
| `description` | `VARCHAR(255)` | No | Descripción funcional del alcance del rol | `NOT NULL` |
| `is_system` | `BOOLEAN` | No | Marca si el rol es canónico del sistema y no eliminable | `DEFAULT TRUE` |
| `created_at` | `TIMESTAMP` | No | Fecha y hora UTC de creación | `DEFAULT CURRENT_TIMESTAMP` |
| `updated_at` | `TIMESTAMP` | No | Fecha y hora UTC de actualización | `DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` |
| `created_by` | `CHAR(36)` | Sí | UUID del actor creador | |
| `updated_by` | `CHAR(36)` | Sí | UUID del actor que modificó | |
| `deleted_at` | `TIMESTAMP` | Sí | Marca de borrado lógico UTC | `NULL` = activo |

#### Tabla 3: `permissions`

| Campo | Tipo | Nulo | Descripción | Restricciones |
|---|---|---|---|---|
| `id` | `CHAR(36)` | No | Identificador único UUID v4 del permiso | `PRIMARY KEY (id)` (`pk_permissions`) |
| `code` | `VARCHAR(80)` | No | Código único del permiso (`recurso:accion[:alcance]`) | `UNIQUE` (`uq_permissions_code`) |
| `resource` | `VARCHAR(40)` | No | Recurso de negocio protegido (`users`, `units`, `billing`, `visits`, `reports`, etc.) | `NOT NULL` |
| `action` | `VARCHAR(30)` | No | Acción autorizada sobre el recurso | `CHECK (action IN ('create','read','update','delete','manage','approve','export'))` (`chk_permissions_action`) |
| `description` | `VARCHAR(255)` | No | Descripción de la capacidad que otorga el permiso | `NOT NULL` |
| `created_at` | `TIMESTAMP` | No | Fecha y hora UTC de creación | `DEFAULT CURRENT_TIMESTAMP` |
| `updated_at` | `TIMESTAMP` | No | Fecha y hora UTC de actualización | `DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` |
| `created_by` | `CHAR(36)` | Sí | UUID del actor creador | |
| `updated_by` | `CHAR(36)` | Sí | UUID del actor modificador | |
| `deleted_at` | `TIMESTAMP` | Sí | Marca de borrado lógico UTC | `NULL` = activo |

#### Tabla 4: `user_roles`

| Campo | Tipo | Nulo | Descripción | Restricciones |
|---|---|---|---|---|
| `user_id` | `CHAR(36)` | No | Cuenta de usuario a la que se asigna el rol | `PRIMARY KEY (user_id, role_id)` (`pk_user_roles`), `FK fk_user_roles_users → users(id) ON DELETE CASCADE` |
| `role_id` | `CHAR(36)` | No | Rol RBAC asignado al usuario | `PRIMARY KEY (user_id, role_id)` (`pk_user_roles`), `FK fk_user_roles_roles → roles(id) ON DELETE RESTRICT` |
| `assigned_at` | `TIMESTAMP` | No | Marca UTC en que se otorgó el rol | `DEFAULT CURRENT_TIMESTAMP` |
| `created_at` | `TIMESTAMP` | No | Fecha y hora UTC de creación | `DEFAULT CURRENT_TIMESTAMP` |
| `updated_at` | `TIMESTAMP` | No | Fecha y hora UTC de actualización | `DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` |
| `created_by` | `CHAR(36)` | Sí | UUID del administrador que asignó el rol | |
| `updated_by` | `CHAR(36)` | Sí | UUID del último actor modificador | |
| `deleted_at` | `TIMESTAMP` | Sí | Marca de borrado lógico UTC (revocación trazable) | `NULL` = asignación vigente |

#### Tabla 5: `role_permissions`

| Campo | Tipo | Nulo | Descripción | Restricciones |
|---|---|---|---|---|
| `role_id` | `CHAR(36)` | No | Rol al cual pertenece el permiso | `PRIMARY KEY (role_id, permission_id)` (`pk_role_permissions`), `FK fk_role_permissions_roles → roles(id) ON DELETE CASCADE` |
| `permission_id` | `CHAR(36)` | No | Permiso otorgado al rol | `PRIMARY KEY (role_id, permission_id)` (`pk_role_permissions`), `FK fk_role_permissions_permissions → permissions(id) ON DELETE RESTRICT` |
| `granted_at` | `TIMESTAMP` | No | Marca UTC de concesión del permiso | `DEFAULT CURRENT_TIMESTAMP` |
| `created_at` | `TIMESTAMP` | No | Fecha y hora UTC de creación | `DEFAULT CURRENT_TIMESTAMP` |
| `updated_at` | `TIMESTAMP` | No | Fecha y hora UTC de actualización | `DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` |
| `created_by` | `CHAR(36)` | Sí | UUID del actor creador | |
| `updated_by` | `CHAR(36)` | Sí | UUID del actor modificador | |
| `deleted_at` | `TIMESTAMP` | Sí | Marca de borrado lógico UTC | `NULL` = activo |

#### Tabla 6: `refresh_tokens`

| Campo | Tipo | Nulo | Descripción | Restricciones |
|---|---|---|---|---|
| `id` | `CHAR(36)` | No | Identificador único UUID v4 del refresh token | `PRIMARY KEY (id)` (`pk_refresh_tokens`) |
| `user_id` | `CHAR(36)` | No | Usuario propietario de la sesión | `FK fk_refresh_tokens_users → users(id) ON DELETE CASCADE` |
| `token_hash` | `VARCHAR(255)` | No | Hash criptográfico con sal del token opaco | `UNIQUE` (`uq_refresh_tokens_token_hash`), `CHECK (CHAR_LENGTH(token_hash) >= 60)` (`chk_refresh_tokens_hash_len`) |
| `family_id` | `CHAR(36)` | No | Identificador de familia de rotación para detección de reúso (`BR-03`) | `NOT NULL` |
| `revoked` | `BOOLEAN` | No | Indica si el token fue rotado o revocado por cierre de sesión/incidente | `DEFAULT FALSE` |
| `replaced_by` | `CHAR(36)` | Sí | ID del nuevo refresh token emitido al rotar este registro | `FK fk_refresh_tokens_replaced_by → refresh_tokens(id) ON DELETE SET NULL` |
| `client_ip` | `VARCHAR(45)` | Sí | Dirección IP (IPv4 o IPv6) de origen de la emisión para auditoría | Formato IPv4/IPv6 (dato personal) |
| `expires_at` | `TIMESTAMP` | No | Fecha y hora UTC de expiración (7 días tras emisión) | `CHECK (expires_at > created_at)` (`chk_refresh_tokens_expires`) |
| `created_at` | `TIMESTAMP` | No | Fecha y hora UTC de emisión | `DEFAULT CURRENT_TIMESTAMP` |
| `updated_at` | `TIMESTAMP` | No | Fecha y hora UTC de última actualización (revocación/rotación) | `DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` |
| `created_by` | `CHAR(36)` | Sí | UUID del actor creador | |
| `updated_by` | `CHAR(36)` | Sí | UUID del actor modificador | |
| `deleted_at` | `TIMESTAMP` | Sí | Marca de borrado lógico UTC | `NULL` = activo |

#### Tabla 7: `outbox`

| Campo | Tipo | Nulo | Descripción | Restricciones |
|---|---|---|---|---|
| `id` | `CHAR(36)` | No | Identificador interno UUID v4 de la fila en outbox | `PRIMARY KEY (id)` (`pk_outbox`) |
| `event_id` | `CHAR(36)` | No | Identificador global único de idempotencia del evento | `UNIQUE` (`uq_outbox_event_id`) |
| `event_type` | `VARCHAR(100)` | No | Nombre del evento de dominio (`UserRegistered`, `UserActivated`) | `NOT NULL` |
| `aggregate_type` | `VARCHAR(100)` | No | Tipo de agregado origen (`User`) | `NOT NULL` |
| `aggregate_id` | `CHAR(36)` | No | UUID del agregado `users.id` que originó el evento | Referencia lógica al agregado local |
| `payload` | `JSON` | No | Carga útil serializada del evento (sin contraseñas ni PII sensible) | `NOT NULL` |
| `routing_key` | `VARCHAR(150)` | No | Clave de enrutamiento RabbitMQ (`iam.user.registered`, `iam.user.activated`) | `NOT NULL` |
| `status` | `VARCHAR(20)` | No | Estado de despacho hacia el bróker | `DEFAULT 'PENDING'`, `CHECK (status IN ('PENDING','PUBLISHED','FAILED'))` (`chk_outbox_status`) |
| `retry_count` | `INT` | No | Número de reintentos de publicación acumulados | `DEFAULT 0`, `CHECK (retry_count BETWEEN 0 AND 10)` (`chk_outbox_retry_count`) |
| `occurred_at` | `DATETIME(3)` | No | Marca temporal UTC con milisegundos para orden estricto de publicación | `DEFAULT CURRENT_TIMESTAMP(3)` |
| `created_at` | `TIMESTAMP` | No | Fecha y hora UTC de inserción | `DEFAULT CURRENT_TIMESTAMP` |
| `updated_at` | `TIMESTAMP` | No | Fecha y hora UTC de actualización de estado | `DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` |
| `created_by` | `CHAR(36)` | Sí | UUID del actor creador | |
| `updated_by` | `CHAR(36)` | Sí | UUID del worker/actor modificador | |
| `deleted_at` | `TIMESTAMP` | Sí | Marca de borrado lógico UTC | `NULL` = activo |

### Índices justificados

| Índice | Tabla | Columnas | Consulta concreta que lo justifica |
|---|---|---|---|
| `idx_users_status_deleted` | `users` | `(status, deleted_at)` | Listado administrativo de cuentas activas o pendientes de activación (`GET /api/v1/users?status=...`, `FR20`). |
| `idx_users_person_id` | `users` | `(person_id)` | Búsqueda de cuenta asociada a una persona proveniente de `04-people-service` sin hacer *full table scan*. |
| `idx_user_roles_role_id` | `user_roles` | `(role_id)` | Consulta inversa para listar todos los usuarios que poseen un rol específico (`FR20`) y soporte a FK. |
| `idx_role_permissions_permission_id` | `role_permissions` | `(permission_id)` | Auditoría de seguridad para determinar qué roles poseen un permiso crítico y soporte a FK. |
| `idx_refresh_tokens_user_id` | `refresh_tokens` | `(user_id)` | Cierre de todas las sesiones activas de un usuario (`POST /logout`, cambio de contraseña) y soporte a FK. |
| `idx_refresh_tokens_family_revoked` | `refresh_tokens` | `(family_id, revoked)` | Revocación instantánea de toda la familia de tokens cuando se detecta reúso de un token rotado (`BR-03`). |
| `idx_refresh_tokens_expires_at` | `refresh_tokens` | `(expires_at)` | Purga periódica o marca lógica de tokens vencidos sin bloquear sesiones vigentes. |
| `idx_outbox_status_occurred` | `outbox` | `(status, occurred_at)` | Polling ordenado del *Outbox Relay* (`WHERE status = 'PENDING' ORDER BY occurred_at ASC LIMIT 100`, `ADR-005`). |

---

## 4. Verificación del estándar de nombrado y modelado (D2)

Verificación sobre el **100 % de las 7 tablas** de `02-auth-service` contra las 9 reglas declaradas por el equipo en [`06-data/modeling-conventions.md`](../../../06-data/modeling-conventions.md):

| # | Regla del equipo (`modeling-conventions.md`) | Cumple en mis 7 tablas | Corrección realizada sobre el borrador previo |
|---|---|---|---|
| **R1** | Tablas en plural, minúsculas y `snake_case`, sin prefijos (`tbl_`) ni acentos | Sí | Se estandarizaron las 7 tablas: `users`, `roles`, `permissions`, `user_roles`, `role_permissions`, `refresh_tokens`, `outbox`. |
| **R2** | Columnas en `snake_case`, descriptivas, sin abreviaturas; booleanos claros | Sí | Se mantuvo `password_hash`, `email_verified`, `failed_attempts`, `is_system`, `revoked`; sin abreviaturas opacas. |
| **R3** | FK como `<entidad_singular>_id` con restricción `fk_<tabla>_<ref>` y `ON DELETE` explícito; cero FKs a otros servicios | Sí | Se agregaron las 6 FKs internas nombradas con `ON DELETE` (`CASCADE`, `RESTRICT`, `SET NULL`) y se verificó que `users.person_id` no tenga FK SQL. |
| **R4** | PK `id CHAR(36)` en entidades propias; PK compuesta en tablas intermedias N:M | Sí | `user_roles` usa `PRIMARY KEY (user_id, role_id)` y `role_permissions` usa `PRIMARY KEY (role_id, permission_id)`; las 5 tablas de entidad usan `id CHAR(36)`. |
| **R5** | Fechas y horas en UTC (`TIMESTAMP` / `DATETIME(3)`) con sufijo `_at` o `_until`; nunca `VARCHAR` | Sí | Se añadió `occurred_at DATETIME(3)` en `outbox` y todas las marcas de tiempo en `users`, `roles`, `permissions`, `user_roles`, `role_permissions` y `refresh_tokens` son `TIMESTAMP` UTC. |
| **R6** | Auditoría (`created_at`, `updated_at`, `created_by`, `updated_by`) y borrado lógico (`deleted_at`) en el 100 % de las tablas | Sí | El borrador anterior omitía `created_by`, `updated_by` en todas las tablas y `updated_at`/`deleted_at` en `refresh_tokens` y `outbox`; se completaron en las 7 tablas. |
| **R7** | Índices `idx_<tabla>_<columna(s)>` cubriendo FKs internas y filtros frecuentes | Sí | Se definieron y justificaron 8 índices con prefijo `idx_` cubriendo todas las FKs y consultas clave. |
| **R8** | Restricciones `uq_<tabla>_<col>` y `chk_<tabla>_<regla>` con nombre explícito | Sí | Se nombraron explícitamente las 6 `UNIQUE` (`uq_`) y 8 `CHECK` (`chk_`) vinculadas a reglas `BR-01`..`BR-03`. |
| **R9** | Referencias externas como `<entidad>_id CHAR(36)` sin FK, declarando dueño y mecanismo | Sí | `users.person_id` documentada explícitamente con dueño `04-people-service` y mecanismo API REST (`GET /api/v1/people/{id}`). |

---

## 5. Selección del motor de base de datos (D3)

| Elemento | Justificación técnica concreta para `02-auth-service` |
|---|---|
| **Motor y versión** | **MySQL 8.0** (`ENGINE=InnoDB`, `utf8mb4_unicode_ci`) |
| **Condición 1 — Atomicidad ACID en autenticación y rotación (`BR-02`, `BR-03`)** | Al rotar un refresh token o bloquear una cuenta tras 5 intentos fallidos, el servicio actualiza `refresh_tokens.revoked`, inserta el nuevo token con `replaced_by` y, ante reúso, revoca toda la `family_id` dentro de una sola transacción ACID con aislamiento *Repeatable Read*, impidiendo condiciones de carrera. |
| **Condición 2 — Integridad declarativa RBAC y patrón Outbox (`FR20`, `ADR-005`)** | El esquema relacional de 7 tablas (`users` ↔ `user_roles` ↔ `roles` ↔ `role_permissions` ↔ `permissions`) exige llaves primarias compuestas, llaves foráneas internas con `ON DELETE RESTRICT/CASCADE`, restricciones `CHECK` reales (soportadas nativamente desde MySQL 8.0.16) y escritura transaccional conjunta de `users` + `outbox`. |
| **Condición 3 — Patrón de consultas de baja latencia por índices B-Tree** | El 95 % del tráfico de `02-auth-service` son búsquedas puntuales por llave única (`email`, `token_hash`), joins pequeños de RBAC (`user_id → roles → permissions`) y polling ordenado de `outbox(status, occurred_at)`, cargas ideales para índices B-Tree agrupados de InnoDB con latencia < 5 ms. |
| **Condición 4 — Volumen y trazabilidad predecible** | Un conjunto residencial mixto gestiona entre 200 y 5.000 cuentas activas, 5 roles, ~40 permisos y ~10.000 tokens rotativos al año: volumen plenamente manejable en una instancia dedicada `iam_db` con respaldos consistentes en caliente (`mysqldump --single-transaction`). |
| **Alternativa descartada y razón** | **MongoDB (documental):** descartado porque el modelo de identidad tiene estructura estricta y estable, requiere relaciones N:M normalizadas (`user_roles`, `role_permissions`) con integridad referencial nativa en el motor y transacciones multi-tabla frecuentes entre usuarios, tokens y outbox; la flexibilidad sin esquema agregaría riesgo de inconsistencias de seguridad sin aportar beneficio. |
| **Coherencia arquitectónica** | 100 % alineado con `ADR-004` (*Database per Service* sobre MySQL 8.0), `05-architecture/overview.md`, `06-data/models.md` y el stack del equipo (Java 25 + Spring Boot 4.0.8 + Flyway). |

---

## Schema migration

- **Herramienta:** Scripts SQL versionados ejecutados automáticamente por el contenedor oficial `mysql:8.0` al inicializar un volumen vacío (sintaxis 100 % compatible con **Flyway** en `resi-complex-iam-service` con `spring.jpa.hibernate.ddl-auto=validate`).
- **Ubicación:** `09-microservices/services/02-auth-service/db/migrations/`
- **Convención de nombres:** `V<n>__<descripcion_en_snake_case>.sql`:
  - `V1__create_schema.sql` — Esquema `iam_db` y las 7 tablas con PK, tipos, `NOT NULL`, auditoría y `deleted_at`.
  - `V2__constraints_indexes.sql` — 6 FKs internas con `ON DELETE`, 6 `UNIQUE`, 10 `CHECK`, 8 índices, 2 vistas (`v_active_user_roles`, `v_role_permission_matrix`), función `fn_count_active_sessions` y 2 disparadores `BEFORE INSERT`/`BEFORE UPDATE`.
  - `V3__security_roles.sql` — 3 roles de mínimo privilegio (`iam_app_role`, `iam_outbox_worker_role`, `iam_audit_readonly_role`), `REVOKE` explícito, `GRANT` por objeto y cuenta local de verificación sin contraseña.
  - `V4__seed.sql` — Datos ficticios iniciales (6 usuarios, 5 roles, 8 permisos, 6 `user_roles`, 10 `role_permissions`, 6 `refresh_tokens`, 5 `outbox`).
- **Regla de inmutabilidad:** Una migración ya aplicada **nunca se edita**; cualquier evolución futura del esquema (por ejemplo, añadir MFA o nuevas columnas) se entrega en un archivo nuevo (`V5__...`, `V6__...`) siguiendo el patrón *Expand and Contract*.
- **Estrategia de reversión:**
  - *Entorno local:* recrear desde cero con `docker compose down -v` seguido de `docker compose up -d`.
  - *Entornos con datos reales (staging/producción):* generar copia de seguridad lógica previa (`mysqldump --single-transaction --routines --triggers iam_db > backup_pre_vN.sql`), validar la restauración en un contenedor aislado y aplicar una migración compensatoria hacia adelante (`V<n+1>__revert_...sql`) sin destruir historial de auditoría.
