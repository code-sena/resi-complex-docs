# Diccionario de datos del equipo — `resi-complex`

> **Archivo compartido de la Guía 1 (Artefacto D1).**  
> Cada aprendiz agrega al final de este archivo **únicamente su sección** desde su rama `g1/<NN-servicio>-<usuario>`, sin modificar ni borrar las secciones de sus compañeros.  
> El diccionario debe cubrir el **100 % de las tablas y columnas** del servicio y coincidir exactamente con el modelo lógico en `09-microservices/services/NN-<servicio>/data-model.md`.

## Formato obligatorio por servicio

```markdown
## Servicio: NN-<servicio> (@usuario)

| Tabla | Columna | Tipo | Tamaño | Nulo | Restricciones | Dominio / valores | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|
| `nombre_tabla` | `nombre_columna` | VARCHAR | 255 | No | UNIQUE | Descripción del dominio | Para qué sirve la columna | Sí / No |
```

---

<!-- Cada aprendiz agrega su sección debajo de esta línea desde su rama g1/<NN-servicio>-<usuario> -->

## Servicio: 02-auth-service (@Trujillo7915)

| Tabla | Columna | Tipo | Tamaño | Nulo | Restricciones | Dominio / valores | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|
| `users` | `id` | CHAR | 36 | No | PK (`pk_users`) | UUID v4 | Identificador único de la cuenta de usuario | No |
| `users` | `email` | VARCHAR | 255 | No | UNIQUE (`uq_users_email`), CHECK (`chk_users_email_format`) | Correo RFC en minúsculas (`%@%.%`) | Identificador único de inicio de sesión | **Sí** |
| `users` | `password_hash` | VARCHAR | 255 | No | CHECK (`chk_users_password_hash_len`, longitud ≥ 60) | Hash BCrypt con sal (costo ≥ 12) | Credencial irreversible de autenticación | No |
| `users` | `person_id` | CHAR | 36 | Sí | UNIQUE (`uq_users_person_id`), sin FK | UUID v4 de `04-people-service` o `NULL` | Referencia lógica a la persona dueña de la cuenta | No |
| `users` | `status` | VARCHAR | 20 | No | DEFAULT `'PENDING_ACTIVATION'`, CHECK (`chk_users_status`) | `PENDING_ACTIVATION`, `ACTIVE`, `INACTIVE`, `LOCKED` | Estado del ciclo de vida de la cuenta | No |
| `users` | `email_verified` | BOOLEAN | 1 | No | DEFAULT `FALSE` | `TRUE` / `FALSE` | Indica si el correo electrónico fue verificado | No |
| `users` | `failed_attempts` | INT | 11 | No | DEFAULT `0`, CHECK (`chk_users_failed_attempts`) | Entero `0` a `10` | Intentos fallidos consecutivos de login (`BR-02`) | No |
| `users` | `locked_until` | TIMESTAMP | — | Sí | — | Marca temporal UTC o `NULL` | Instante hasta el cual la cuenta queda bloqueada | No |
| `users` | `created_at` | TIMESTAMP | — | No | DEFAULT `CURRENT_TIMESTAMP` | Marca temporal UTC | Fecha y hora de creación del registro | No |
| `users` | `updated_at` | TIMESTAMP | — | No | DEFAULT `CURRENT_TIMESTAMP ON UPDATE` | Marca temporal UTC | Fecha y hora de última modificación | No |
| `users` | `created_by` | CHAR | 36 | Sí | — | UUID v4 o `NULL` | Actor que creó la cuenta | No |
| `users` | `updated_by` | CHAR | 36 | Sí | — | UUID v4 o `NULL` | Último actor que modificó la cuenta | No |
| `users` | `deleted_at` | TIMESTAMP | — | Sí | — | Marca temporal UTC o `NULL` | Borrado lógico (`NULL` = activo) | No |
| `roles` | `id` | CHAR | 36 | No | PK (`pk_roles`) | UUID v4 | Identificador único del rol RBAC | No |
| `roles` | `code` | VARCHAR | 30 | No | UNIQUE (`uq_roles_code`), CHECK (`chk_roles_code`) | `ADMINISTRATOR`, `BOARD`, `PERSON`, `MAINTENANCE_STAFF`, `SECURITY_GUARD` | Código canónico del rol en `resi-complex` | No |
| `roles` | `name` | VARCHAR | 80 | No | NOT NULL | Texto descriptivo | Nombre legible del rol | No |
| `roles` | `description` | VARCHAR | 255 | No | NOT NULL | Texto descriptivo | Alcance funcional y operativo del rol | No |
| `roles` | `is_system` | BOOLEAN | 1 | No | DEFAULT `TRUE` | `TRUE` / `FALSE` | Indica si es un rol reservado del sistema | No |
| `roles` | `created_at` | TIMESTAMP | — | No | DEFAULT `CURRENT_TIMESTAMP` | Marca temporal UTC | Fecha y hora de creación | No |
| `roles` | `updated_at` | TIMESTAMP | — | No | DEFAULT `CURRENT_TIMESTAMP ON UPDATE` | Marca temporal UTC | Fecha y hora de última modificación | No |
| `roles` | `created_by` | CHAR | 36 | Sí | — | UUID v4 o `NULL` | Actor creador del rol | No |
| `roles` | `updated_by` | CHAR | 36 | Sí | — | UUID v4 o `NULL` | Último actor modificador | No |
| `roles` | `deleted_at` | TIMESTAMP | — | Sí | — | Marca temporal UTC o `NULL` | Borrado lógico (`NULL` = activo) | No |
| `permissions` | `id` | CHAR | 36 | No | PK (`pk_permissions`) | UUID v4 | Identificador único del permiso | No |
| `permissions` | `code` | VARCHAR | 80 | No | UNIQUE (`uq_permissions_code`) | `recurso:accion[:alcance]` | Código único del permiso para claims JWT | No |
| `permissions` | `resource` | VARCHAR | 40 | No | NOT NULL | `users`, `units`, `billing`, `visits`, `reports`, etc. | Recurso de negocio protegido | No |
| `permissions` | `action` | VARCHAR | 30 | No | CHECK (`chk_permissions_action`) | `create`, `read`, `update`, `delete`, `manage`, `approve`, `export` | Acción permitida sobre el recurso | No |
| `permissions` | `description` | VARCHAR | 255 | No | NOT NULL | Texto descriptivo | Detalle de la operación habilitada | No |
| `permissions` | `created_at` | TIMESTAMP | — | No | DEFAULT `CURRENT_TIMESTAMP` | Marca temporal UTC | Fecha y hora de creación | No |
| `permissions` | `updated_at` | TIMESTAMP | — | No | DEFAULT `CURRENT_TIMESTAMP ON UPDATE` | Marca temporal UTC | Fecha y hora de última modificación | No |
| `permissions` | `created_by` | CHAR | 36 | Sí | — | UUID v4 o `NULL` | Actor creador del permiso | No |
| `permissions` | `updated_by` | CHAR | 36 | Sí | — | UUID v4 o `NULL` | Último actor modificador | No |
| `permissions` | `deleted_at` | TIMESTAMP | — | Sí | — | Marca temporal UTC o `NULL` | Borrado lógico (`NULL` = activo) | No |
| `user_roles` | `user_id` | CHAR | 36 | No | PK (`pk_user_roles`), FK (`fk_user_roles_users` → `users.id` ON DELETE CASCADE) | UUID v4 existente en `users` | Usuario al que se asigna el rol | No |
| `user_roles` | `role_id` | CHAR | 36 | No | PK (`pk_user_roles`), FK (`fk_user_roles_roles` → `roles.id` ON DELETE RESTRICT) | UUID v4 existente en `roles` | Rol RBAC asignado al usuario | No |
| `user_roles` | `assigned_at` | TIMESTAMP | — | No | DEFAULT `CURRENT_TIMESTAMP` | Marca temporal UTC | Instante de asignación del rol | No |
| `user_roles` | `created_at` | TIMESTAMP | — | No | DEFAULT `CURRENT_TIMESTAMP` | Marca temporal UTC | Fecha y hora de creación | No |
| `user_roles` | `updated_at` | TIMESTAMP | — | No | DEFAULT `CURRENT_TIMESTAMP ON UPDATE` | Marca temporal UTC | Fecha y hora de última modificación | No |
| `user_roles` | `created_by` | CHAR | 36 | Sí | — | UUID v4 o `NULL` | Administrador que asignó el rol | No |
| `user_roles` | `updated_by` | CHAR | 36 | Sí | — | UUID v4 o `NULL` | Último actor modificador | No |
| `user_roles` | `deleted_at` | TIMESTAMP | — | Sí | — | Marca temporal UTC o `NULL` | Borrado lógico de la asignación | No |
| `role_permissions` | `role_id` | CHAR | 36 | No | PK (`pk_role_permissions`), FK (`fk_role_permissions_roles` → `roles.id` ON DELETE CASCADE) | UUID v4 existente en `roles` | Rol propietario del permiso | No |
| `role_permissions` | `permission_id` | CHAR | 36 | No | PK (`pk_role_permissions`), FK (`fk_role_permissions_permissions` → `permissions.id` ON DELETE RESTRICT) | UUID v4 existente en `permissions` | Permiso asociado al rol | No |
| `role_permissions` | `granted_at` | TIMESTAMP | — | No | DEFAULT `CURRENT_TIMESTAMP` | Marca temporal UTC | Instante en que se concedió el permiso | No |
| `role_permissions` | `created_at` | TIMESTAMP | — | No | DEFAULT `CURRENT_TIMESTAMP` | Marca temporal UTC | Fecha y hora de creación | No |
| `role_permissions` | `updated_at` | TIMESTAMP | — | No | DEFAULT `CURRENT_TIMESTAMP ON UPDATE` | Marca temporal UTC | Fecha y hora de última modificación | No |
| `role_permissions` | `created_by` | CHAR | 36 | Sí | — | UUID v4 o `NULL` | Actor que otorgó el permiso | No |
| `role_permissions` | `updated_by` | CHAR | 36 | Sí | — | UUID v4 o `NULL` | Último actor modificador | No |
| `role_permissions` | `deleted_at` | TIMESTAMP | — | Sí | — | Marca temporal UTC o `NULL` | Borrado lógico del vínculo | No |
| `refresh_tokens` | `id` | CHAR | 36 | No | PK (`pk_refresh_tokens`) | UUID v4 | Identificador único del refresh token | No |
| `refresh_tokens` | `user_id` | CHAR | 36 | No | FK (`fk_refresh_tokens_users` → `users.id` ON DELETE CASCADE) | UUID v4 existente en `users` | Propietario de la sesión rotativa | No |
| `refresh_tokens` | `token_hash` | VARCHAR | 255 | No | UNIQUE (`uq_refresh_tokens_token_hash`), CHECK (`chk_refresh_tokens_hash_len`, longitud ≥ 60) | Hash criptográfico con sal | Representación irreversible del token opaco | No |
| `refresh_tokens` | `family_id` | CHAR | 36 | No | NOT NULL | UUID v4 | Familia de rotación para revocación ante reúso (`BR-03`) | No |
| `refresh_tokens` | `revoked` | BOOLEAN | 1 | No | DEFAULT `FALSE` | `TRUE` / `FALSE` | Marca de token revocado o rotado | No |
| `refresh_tokens` | `replaced_by` | CHAR | 36 | Sí | FK (`fk_refresh_tokens_replaced_by` → `refresh_tokens.id` ON DELETE SET NULL) | UUID v4 de otro token o `NULL` | Token sucesor generado durante la rotación | No |
| `refresh_tokens` | `client_ip` | VARCHAR | 45 | Sí | — | Dirección IPv4 o IPv6 | IP de origen de la emisión para auditoría | **Sí** |
| `refresh_tokens` | `expires_at` | TIMESTAMP | — | No | CHECK (`chk_refresh_tokens_expires`, `expires_at > created_at`) | Marca temporal UTC (+7 días) | Fecha y hora de vencimiento del token | No |
| `refresh_tokens` | `created_at` | TIMESTAMP | — | No | DEFAULT `CURRENT_TIMESTAMP` | Marca temporal UTC | Fecha y hora de emisión | No |
| `refresh_tokens` | `updated_at` | TIMESTAMP | — | No | DEFAULT `CURRENT_TIMESTAMP ON UPDATE` | Marca temporal UTC | Fecha y hora de última modificación | No |
| `refresh_tokens` | `created_by` | CHAR | 36 | Sí | — | UUID v4 o `NULL` | Actor creador | No |
| `refresh_tokens` | `updated_by` | CHAR | 36 | Sí | — | UUID v4 o `NULL` | Último actor modificador | No |
| `refresh_tokens` | `deleted_at` | TIMESTAMP | — | Sí | — | Marca temporal UTC o `NULL` | Borrado lógico (`NULL` = activo) | No |
| `outbox` | `id` | CHAR | 36 | No | PK (`pk_outbox`) | UUID v4 | Identificador interno del registro outbox | No |
| `outbox` | `event_id` | CHAR | 36 | No | UNIQUE (`uq_outbox_event_id`) | UUID v4 | Identificador global de idempotencia del evento | No |
| `outbox` | `event_type` | VARCHAR | 100 | No | NOT NULL | `UserRegistered`, `UserActivated` | Tipo de evento de dominio publicado | No |
| `outbox` | `aggregate_type` | VARCHAR | 100 | No | NOT NULL | `User` | Nombre del agregado origen | No |
| `outbox` | `aggregate_id` | CHAR | 36 | No | NOT NULL | UUID v4 del agregado local | Identificador del usuario que originó el evento | No |
| `outbox` | `payload` | JSON | — | No | NOT NULL | JSON válido (sin secretos/PII sensible) | Carga útil inmutable del evento | No |
| `outbox` | `routing_key` | VARCHAR | 150 | No | NOT NULL | `iam.user.registered`, `iam.user.activated` | Routing key para RabbitMQ (`resicomplex.events`) | No |
| `outbox` | `status` | VARCHAR | 20 | No | DEFAULT `'PENDING'`, CHECK (`chk_outbox_status`) | `PENDING`, `PUBLISHED`, `FAILED` | Estado de entrega del mensaje al bróker | No |
| `outbox` | `retry_count` | INT | 11 | No | DEFAULT `0`, CHECK (`chk_outbox_retry_count`) | Entero `0` a `10` | Número de reintentos de publicación | No |
| `outbox` | `occurred_at` | DATETIME | 3 | No | DEFAULT `CURRENT_TIMESTAMP(3)` | Marca UTC con milisegundos | Instante exacto de ocurrencia para orden de envío | No |
| `outbox` | `created_at` | TIMESTAMP | — | No | DEFAULT `CURRENT_TIMESTAMP` | Marca temporal UTC | Fecha y hora de creación | No |
| `outbox` | `updated_at` | TIMESTAMP | — | No | DEFAULT `CURRENT_TIMESTAMP ON UPDATE` | Marca temporal UTC | Fecha y hora de última modificación | No |
| `outbox` | `created_by` | CHAR | 36 | Sí | — | UUID v4 o `NULL` | Actor que originó la transacción | No |
| `outbox` | `updated_by` | CHAR | 36 | Sí | — | UUID v4 o `NULL` | Worker o actor que actualizó el despacho | No |
| `outbox` | `deleted_at` | TIMESTAMP | — | Sí | — | Marca temporal UTC o `NULL` | Borrado lógico (`NULL` = activo) | No |
