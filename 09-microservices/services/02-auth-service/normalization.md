# Evidencia de Normalización (0FN → 3FN) — `02-auth-service` (`iam_db`)

> **Responsable:** `@Trujillo7915` · **Ficha:** `3239188` · **Guía 1 (RAP 593101 — Artefacto M3)**  
> Este documento demuestra paso a paso la normalización desde `0FN` hasta `3FN` sobre **dos tablas propias** de `02-auth-service`: una tabla con **llave primaria compuesta** (eliminación de dependencias parciales en `2FN`) y una tabla con **dependencia transitiva** (eliminación en `3FN`), convergiendo exactamente al modelo lógico de 7 tablas definido en [`data-model.md`](./data-model.md).

---

## Caso 1 (Llave primaria compuesta — Dependencia parcial en 2FN): Matriz plana de asignación RBAC

### Estado inicial (`0FN`)

En el levantamiento inicial de requerimientos (`FR01`, `FR20`), el equipo representó la matriz de seguridad de `02-auth-service` en una sola tabla plana:

`matriz_rbac_plano(role_id, permission_id, role_code, role_name, role_description, is_system, permission_code, resource, action, permission_description, granted_at, etiquetas_permiso)`

- **Llave primaria compuesta candidata:** `(role_id, permission_id)`
- **Problema de atomicidad detectado:** la columna `etiquetas_permiso` contenía múltiples acciones/etiquetas concatenadas por coma (ej. `"create,read,update"`).

### Dependencias funcionales identificadas

1. `role_id → role_code, role_name, role_description, is_system` *(dependencia parcial respecto a la llave compuesta `(role_id, permission_id)`)*
2. `permission_id → permission_code, resource, action, permission_description` *(dependencia parcial respecto a la llave compuesta `(role_id, permission_id)`)*
3. `(role_id, permission_id) → granted_at` *(dependencia funcional completa)*

### Transformación paso a paso

| Forma normal | Violación encontrada | Acción correctiva aplicada | Estado resultante |
|---|---|---|---|
| **0FN → 1FN** | `etiquetas_permiso` es un atributo **no atómico / multivaluado** (lista separada por comas en una sola celda). | Se elimina la columna multivaluada y cada acción autorizada se representa como una fila individual atómica en `action` con un código único `permission_code` (`recurso:accion`). | `matriz_rbac_1fn(role_id, permission_id, role_code, role_name, role_description, is_system, permission_code, resource, action, permission_description, granted_at)` — PK compuesta `(role_id, permission_id)`. |
| **1FN → 2FN** | **Dependencias parciales** sobre la llave primaria compuesta `(role_id, permission_id)`: `role_code`, `role_name`, `role_description` e `is_system` dependen únicamente de `role_id`; mientras que `permission_code`, `resource`, `action` y `permission_description` dependen únicamente de `permission_id`. Esto provoca anomalías de inserción, actualización y borrado al repetir los datos del rol por cada permiso. | Se descompone en tres tablas: se extraen los atributos dependientes solo de `role_id` a `roles`, los dependientes solo de `permission_id` a `permissions`, y se deja en la tabla intermedia `role_permissions` únicamente la llave compuesta `(role_id, permission_id)` y el atributo propio de la relación (`granted_at`). | - `roles(id PK, code UK, name, description, is_system)`<br>- `permissions(id PK, code UK, resource, action, description)`<br>- `role_permissions(role_id PK/FK, permission_id PK/FK, granted_at)` |
| **2FN → 3FN** | Se revisan dependencias transitivas dentro de cada tabla resultante: en `roles`, ningún atributo no primo determina a otro (`code` es clave candidata); en `permissions`, `resource` y `action` son independientes y dependen directamente de `id` (`code` es clave candidata); en `role_permissions`, `granted_at` depende únicamente de `(role_id, permission_id)`. | Se confirman **cero dependencias transitivas** y se incorporan las columnas estándar del equipo (`created_at`, `updated_at`, `created_by`, `updated_by`, `deleted_at`) definidas en `06-data/modeling-conventions.md`. | **Tablas en 3FN:** `roles`, `permissions` y `role_permissions`, idénticas a [`data-model.md`](./data-model.md). |

---

## Caso 2 (Dependencia transitiva en 3FN): Registro plano de cuentas, roles y sesiones activas

### Estado inicial (`0FN`)

Para el control de login y renovación de sesiones (`FR01`, `BR-02`, `BR-03`), el borrador inicial agrupaba sesión, cuenta de usuario y detalle del rol en una tabla plana:

`sesiones_acceso_plano(token_id, token_hash, family_id, revoked, replaced_by, client_ip, expires_at, user_id, email, password_hash, person_id, status, email_verified, failed_attempts, locked_until, roles_asignados, primary_role_id, role_code, role_name)`

- **Llave primaria:** `token_id`
- **Problema de atomicidad detectado:** `roles_asignados` almacenaba una lista de roles separados por coma (ej. `"ADMINISTRATOR,BOARD"`).

### Dependencias funcionales identificadas

1. `token_id → token_hash, family_id, revoked, replaced_by, client_ip, expires_at, user_id`
2. `user_id → email, password_hash, person_id, status, email_verified, failed_attempts, locked_until, primary_role_id` *(dependencia transitiva desde `token_id` vía `user_id`)*
3. `primary_role_id → role_code, role_name` *(dependencia transitiva desde `user_id` vía `primary_role_id`)*
4. `(user_id, role_id) → assigned_at` *(relación N:M tras eliminar el atributo multivaluado `roles_asignados`)*

### Transformación paso a paso

| Forma normal | Violación encontrada | Acción correctiva aplicada | Estado resultante |
|---|---|---|---|
| **0FN → 1FN** | `roles_asignados` es un atributo **multivaluado** (varios códigos de rol en una misma columna). | Se extrae la asignación usuario–rol a una relación independiente `user_roles(user_id, role_id, assigned_at)` con PK compuesta y se elimina `roles_asignados` de la tabla de sesiones. | `sesiones_acceso_1fn(token_id PK, token_hash, family_id, revoked, replaced_by, client_ip, expires_at, user_id, email, password_hash, person_id, status, email_verified, failed_attempts, locked_until, primary_role_id, role_code, role_name)` + `user_roles(user_id PK, role_id PK, assigned_at)`. |
| **1FN → 2FN** | En `sesiones_acceso_1fn` la llave primaria es simple (`token_id`), por lo que no existen dependencias parciales; en `user_roles`, `assigned_at` depende de la llave compuesta completa `(user_id, role_id)`. | Ambas tablas cumplen `2FN` sin dependencias parciales. | `sesiones_acceso_1fn` y `user_roles` en `2FN`. |
| **2FN → 3FN** | **Dos dependencias transitivas:**<br>1. `token_id → user_id → email, password_hash, person_id, status, email_verified, failed_attempts, locked_until` (cada vez que un usuario rota su token se duplicaban su correo y hash de contraseña, provocando anomalías de actualización al cambiar la clave).<br>2. `user_id → primary_role_id → role_code, role_name` (los datos descriptivos del rol dependían de un atributo no clave). | Se separa la entidad `users` dejando en `refresh_tokens` únicamente la llave foránea `user_id`, y se elimina la dependencia transitiva del rol porque `roles` ya reside en su propia tabla vinculada mediante `user_roles`. | - `users(id PK, email UK, password_hash, person_id UK, status, email_verified, failed_attempts, locked_until)`<br>- `refresh_tokens(id PK, user_id FK, token_hash UK, family_id, revoked, replaced_by FK, client_ip, expires_at)`<br>- `user_roles(user_id PK/FK, role_id PK/FK, assigned_at)`<br>- `roles(id PK, code UK, name, description, is_system)` |

---

## Estado final y verificación de desnormalización

- **Estado final:** Las 7 tablas del modelo lógico de `02-auth-service` (`users`, `roles`, `permissions`, `user_roles`, `role_permissions`, `refresh_tokens` y `outbox`) se encuentran en **3FN** sin atributos multivaluados, sin dependencias parciales y sin dependencias transitivas.
- **Nota sobre `outbox.payload` (JSON):** La columna `payload` en `outbox` almacena la fotografía inmutable (*snapshot*) del evento `UserRegistered` o `UserActivated` en el instante en que ocurrió la transacción (`ADR-005`). Esta desnormalización intencional de mensajería está justificada porque un evento de dominio publicado es un hecho histórico inmutable que no debe alterarse si el usuario modifica su cuenta posteriormente; nunca incluye contraseñas ni datos personales sensibles.
- **Coincidencia con el modelo lógico:** El resultado de ambos casos coincide al 100 % con las tablas, llaves primarias y llaves foráneas internas documentadas en [`data-model.md`](./data-model.md).
