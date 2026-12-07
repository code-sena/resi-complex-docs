# Seguridad de Datos y Tratamiento de Datos Personales — `02-auth-service` (`iam_db`)

> **Responsable:** `@Trujillo7915` · **Ficha:** `3239188` · **Guía 1 (RAP 593101 — Artefactos D4 y D5)**  
> Alineado con `00-governance/security-policy.md`, `ADR-004`, `ADR-006` y la Ley 1581 de 2012 (Colombia — Régimen General de Protección de Datos Personales).

---

## 1. Políticas de seguridad de los datos (D4)

| # | Principio CIA | Política de seguridad | Medida concreta en las tablas y columnas de `02-auth-service` (`iam_db`) |
|---|---|---|---|
| **P-01** | **Integridad** | Validación declarativa de reglas de dominio y estados en el motor | Restricciones nombradas en MySQL 8: `chk_users_status` (`PENDING_ACTIVATION`, `ACTIVE`, `INACTIVE`, `LOCKED`), `chk_users_failed_attempts` (`BETWEEN 0 AND 10`), `chk_roles_code` (5 roles canónicos), `chk_permissions_action`, `chk_refresh_tokens_expires` (`expires_at > created_at`), `chk_outbox_status` y `chk_outbox_retry_count`. |
| **P-02** | **Integridad** | Integridad referencial intra-servicio y trazabilidad sin borrado físico | Las 6 llaves foráneas internas (`fk_user_roles_users`, `fk_user_roles_roles`, `fk_role_permissions_roles`, `fk_role_permissions_permissions`, `fk_refresh_tokens_users`, `fk_refresh_tokens_replaced_by`) impiden registros huérfanos; las 7 tablas incluyen `created_at`, `updated_at`, `created_by`, `updated_by` y borrado lógico `deleted_at`. Ningún rol operativo tiene `DELETE` físico sobre `users`, `roles` ni `refresh_tokens`. |
| **P-03** | **Integridad** | Protección contra robo y reutilización de sesiones (`BR-03`) | `refresh_tokens.token_hash` con restricción `uq_refresh_tokens_token_hash`; cada rotación marca `revoked = TRUE` y enlaza `replaced_by`. Si un token rotado vuelve a presentarse, se revoca toda la familia (`family_id`) dentro de una transacción ACID. |
| **P-04** | **Confidencialidad** | Almacenamiento irreversible de credenciales con **hash y sal** | `users.password_hash` y `refresh_tokens.token_hash` **nunca** se guardan en texto plano ni con cifrado reversible: se almacenan exclusivamente mediante **hash con sal criptográfica única** (**BCrypt con factor de costo ≥ 12**), validado con `chk_users_password_hash_len` y `chk_refresh_tokens_hash_len` (`CHAR_LENGTH >= 60`). |
| **P-05** | **Confidencialidad** | Cifrado de datos en tránsito (TLS) y aislamiento de PII en eventos | Toda conexión JDBC entre `resi-complex-iam-service` y MySQL 8 (`iam_db`) y todo tráfico HTTP/AMQP hacia `api-gateway` y RabbitMQ exige **TLS 1.3** (`require_secure_transport=ON` en producción). Los payloads JSON de `outbox` solo emiten `userId`, `role` y `status`, excluyendo `password_hash`, `token_hash` y `client_ip`. |
| **P-06** | **Confidencialidad** | Segregación de acceso por rol y enmascaramiento para auditoría | El rol de auditoría solo lectura (`iam_audit_readonly_role`) **no tiene permiso** sobre las columnas sensibles `users.password_hash` ni `refresh_tokens.token_hash`; consulta exclusivamente la vista segura `v_active_user_roles` que omite hashes y expone el correo enmascarado. |
| **P-07** | **Disponibilidad** | Copias de seguridad periódicas y replicación aislada | Respaldo lógico consistente completo diario a las 02:00 UTC (`mysqldump --single-transaction --routines --triggers iam_db`) cifrado con AES-256 en almacenamiento externo, complementado con respaldos incrementales de *binlogs* cada hora para cumplir RPO ≤ 1 hora y RTO ≤ 30 minutos. |
| **P-08** | **Disponibilidad** | Pruebas periódicas de restauración verificadas | Ejecución mensual automatizada de una prueba de restauración completa de `iam_db` en un contenedor aislado de verificación, comprobando conteo de filas de las 7 tablas, integridad de llaves foráneas y levantamiento del servicio, con registro firmado del resultado en el runbook operativo. |

---

## 2. Matriz de roles contra el 100 % de las tablas (D5)

Se aplica el principio de **mínimo privilegio**: la cuenta de la aplicación (`iam_app_role`) es distinta de la cuenta de migraciones DDL (`iam_migrations_role`), ningún rol operativo posee privilegios DDL ni `DELETE` físico sobre tablas de identidad/auditoría, y se revoca cualquier acceso por defecto.

| Rol de base de datos | `users` | `roles` | `permissions` | `user_roles` | `role_permissions` | `refresh_tokens` | `outbox` | Justificación de mínimo privilegio |
|---|---|---|---|---|---|---|---|---|
| **`iam_app_role`** *(usuario del microservicio en ejecución)* | `SELECT, INSERT, UPDATE` | `SELECT` | `SELECT` | `SELECT, INSERT, UPDATE` | `SELECT` | `SELECT, INSERT, UPDATE` | `SELECT, INSERT` | Opera autenticación, activación, asignación de roles, rotación de tokens y registro outbox usando borrado lógico (`deleted_at`); sin `DELETE` físico ni DDL. |
| **`iam_outbox_worker_role`** *(publicador asíncrono a RabbitMQ)* | Sin acceso | Sin acceso | Sin acceso | Sin acceso | Sin acceso | Sin acceso | `SELECT, UPDATE` | Solo lee eventos `PENDING` y actualiza `status` / `retry_count` en `outbox`; aislado de credenciales y sesiones. |
| **`iam_audit_readonly_role`** *(auditoría y soporte de seguridad)* | Sin acceso directo *(solo vista `v_active_user_roles` sin `password_hash`)* | `SELECT` | `SELECT` | `SELECT` | `SELECT` | Sin acceso directo *(nunca lee `token_hash`)* | `SELECT` | Permite verificar trazabilidad RBAC y despacho de eventos sin exponer hashes ni permitir escritura. |
| **`iam_migrations_role`** *(solo pipeline CI/CD de despliegues)* | `DDL` (`CREATE, ALTER, INDEX`) | `DDL` | `DDL` | `DDL` | `DDL` | `DDL` | `DDL` | Cuenta separada utilizada únicamente por Flyway / scripts `V1`–`V4` en ventanas de despliegue; credenciales fuera de la aplicación en ejecución. |

---

## 3. Tratamiento de datos personales — Ley 1581 de 2012 (D5)

De acuerdo con la normativa colombiana de protección de datos personales (Ley 1581 de 2012 y Decreto 1377 de 2013), `02-auth-service` aplica minimización estricta de datos: los atributos civiles de residentes (`document_id`, `full_name`, `phone`, dirección) permanecen aislados en `04-people-service`. En `iam_db` existen exactamente **dos columnas** con datos personales:

| Tabla y columna | Categoría del dato | Finalidad específica | Mecanismo de autorización | Plazo de conservación y disposición final | Quién accede | Medida técnica de protección |
|---|---|---|---|---|---|---|
| `users.email` | Dato personal identificador (privado/semiprivado) | Identificar de forma única la cuenta de acceso al conjunto residencial, enviar enlace de activación (`FR20`) y notificar alertas de seguridad (`BR-02`). | Autorización previa, expresa e informada mediante casilla obligatoria de Política de Tratamiento de Datos al registrarse (`POST /register`) o al activar cuenta aprovisionada por administración. | Mientras la cuenta permanezca activa y hasta 1 año tras inactivación/borrado lógico (`deleted_at`) para trazabilidad de auditoría; cumplido el plazo se anonimiza (`anon_<uuid>@deleted.local`). | `iam_app_role` (operación); `iam_audit_readonly_role` únicamente enmascarado vía vista `v_active_user_roles`. | Conexión cifrada TLS 1.3 en tránsito, cifrado del volumen en reposo, acceso segregado por rol y exclusión de logs de aplicación en texto plano. |
| `refresh_tokens.client_ip` | Dato técnico personal indirecto (trazabilidad de conexión) | Detectar inicios de sesión anómalos, investigar incidentes de reúso de tokens (`BR-03`) y respaldar auditoría de seguridad del conjunto. | Informada en el aviso de privacidad y términos de seguridad aceptados en el registro/activación de la cuenta. | Máximo 90 días desde la expiración o revocación del token; luego se purga o enmascara a `NULL` mediante tarea programada. | Exclusivamente `iam_app_role` durante la emisión y auditoría de seguridad autorizada bajo registro. | TLS 1.3 en tránsito, cifrado de disco en reposo, nunca expuesta en respuestas de la API ni en eventos `outbox`. |

> **Nota sobre credenciales (`users.password_hash` y `refresh_tokens.token_hash`):** Aunque no son datos civiles del titular, son secretos de autenticación críticos; se protegen mediante hash irreversible con sal (BCrypt costo ≥ 12), jamás se registran en logs ni se emiten en eventos, y están vedados a roles de consulta o auditoría.
