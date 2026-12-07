# Evidencia de Ejecución desde Cero — `02-auth-service` (`iam_db`)

> **Responsable:** `@Trujillo7915` · **Motor:** MySQL `8.0.46` (`mysql:8.0`, contenedor `auth-service-db`, puerto `3311`)  
> **Fecha de ejecución:** `2026-12-06` (reproducido desde volumen vacío con `docker compose down -v` y `docker compose up -d`).  
> Toda la salida a continuación fue copiada directamente de la terminal sin edición.

---

## 1. Ejecución desde cero (`docker compose down -v` y `up -d`)

```text
$ Copy-Item .env.example .env -Force
$ docker compose down -v
$ docker compose up -d
 Network 02-auth-service_default Creating
 Network 02-auth-service_default Created
 Volume 02-auth-service_auth-service-datos Creating
 Volume 02-auth-service_auth-service-datos Created
 Container auth-service-db Creating
 Container auth-service-db Created
 Container auth-service-db Starting
 Container auth-service-db Started

$ docker compose ps
NAME              IMAGE       COMMAND                  SERVICE           CREATED          STATUS                    PORTS
auth-service-db   mysql:8.0   "docker-entrypoint.s…"   auth-service-db   40 seconds ago   Up 38 seconds (healthy)   0.0.0.0:3311->3306/tcp, [::]:3311->3306/tcp

$ docker compose logs auth-service-db | Select-String -Pattern "initdb\.d|ERROR|ready for connections"
auth-service-db  | 2026-12-07T04:47:05.848048Z 0 [System] [MY-011323] [Server] X Plugin ready for connections. Socket: /var/run/mysqld/mysqlx.sock
auth-service-db  | 2026-12-07T04:47:05.848928Z 0 [System] [MY-010931] [Server] /usr/sbin/mysqld: ready for connections. Version: '8.0.46'  socket: '/var/run/mysqld/mysqld.sock'  port: 0  MySQL Community Server - GPL.
auth-service-db  | 2026-12-07 04:47:14+00:00 [Note] [Entrypoint]: /usr/local/bin/docker-entrypoint.sh: running /docker-entrypoint-initdb.d/V1__create_schema.sql
auth-service-db  | 2026-12-07 04:47:14+00:00 [Note] [Entrypoint]: /usr/local/bin/docker-entrypoint.sh: running /docker-entrypoint-initdb.d/V2__constraints_indexes.sql
auth-service-db  | 2026-12-07 04:47:16+00:00 [Note] [Entrypoint]: /usr/local/bin/docker-entrypoint.sh: running /docker-entrypoint-initdb.d/V3__security_roles.sql
auth-service-db  | 2026-12-07 04:47:17+00:00 [Note] [Entrypoint]: /usr/local/bin/docker-entrypoint.sh: running /docker-entrypoint-initdb.d/V4__seed.sql
auth-service-db  | 2026-12-07T04:47:21.957684Z 0 [System] [MY-011323] [Server] X Plugin ready for connections. Bind-address: '::' port: 33060, socket: /var/run/mysqld/mysqlx.sock
auth-service-db  | 2026-12-07T04:47:21.958937Z 0 [System] [MY-010931] [Server] /usr/sbin/mysqld: ready for connections. Version: '8.0.46'  socket: '/var/run/mysqld/mysqld.sock'  port: 3306  MySQL Community Server - GPL.
```

---

## 2. Objetos creados (tablas, vistas, conteo de semillas, `SHOW CREATE TABLE`, función, disparadores y permisos)

### 2.1 Tablas y vistas (`SHOW FULL TABLES FROM iam_db;`) y conteo de filas (`V4__seed.sql`)

```text
+--------------------------+------------+
| Tables_in_iam_db         | Table_type |
+--------------------------+------------+
| outbox                   | BASE TABLE |
| permissions              | BASE TABLE |
| refresh_tokens           | BASE TABLE |
| role_permissions         | BASE TABLE |
| roles                    | BASE TABLE |
| user_roles               | BASE TABLE |
| users                    | BASE TABLE |
| v_active_user_roles      | VIEW       |
| v_role_permission_matrix | VIEW       |
+--------------------------+------------+

+------------------+-------+
| tabla            | filas |
+------------------+-------+
| users            |     6 |
| roles            |     5 |
| permissions      |     8 |
| user_roles       |     6 |
| role_permissions |    10 |
| refresh_tokens   |     6 |
| outbox           |     5 |
+------------------+-------+
```

### 2.2 Estructura y restricciones (`SHOW CREATE TABLE` de `users`, `refresh_tokens` y `user_roles`)

```text
*************************** 1. row ***************************
       Table: users
Create Table: CREATE TABLE `users` (
  `id` char(36) COLLATE utf8mb4_unicode_ci NOT NULL,
  `email` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `password_hash` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `person_id` char(36) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `status` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'PENDING_ACTIVATION',
  `email_verified` tinyint(1) NOT NULL DEFAULT '0',
  `failed_attempts` int NOT NULL DEFAULT '0',
  `locked_until` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `created_by` char(36) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `updated_by` char(36) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `deleted_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_users_email` (`email`),
  UNIQUE KEY `uq_users_person_id` (`person_id`),
  KEY `idx_users_status_deleted` (`status`,`deleted_at`),
  KEY `idx_users_person_id` (`person_id`),
  CONSTRAINT `chk_users_email_format` CHECK ((`email` like _utf8mb4'%@%.%')),
  CONSTRAINT `chk_users_failed_attempts` CHECK ((`failed_attempts` between 0 and 10)),
  CONSTRAINT `chk_users_password_hash_len` CHECK ((char_length(`password_hash`) >= 60)),
  CONSTRAINT `chk_users_status` CHECK ((`status` in (_utf8mb4'PENDING_ACTIVATION',_utf8mb4'ACTIVE',_utf8mb4'INACTIVE',_utf8mb4'LOCKED')))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
*************************** 1. row ***************************
       Table: refresh_tokens
Create Table: CREATE TABLE `refresh_tokens` (
  `id` char(36) COLLATE utf8mb4_unicode_ci NOT NULL,
  `user_id` char(36) COLLATE utf8mb4_unicode_ci NOT NULL,
  `token_hash` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `family_id` char(36) COLLATE utf8mb4_unicode_ci NOT NULL,
  `revoked` tinyint(1) NOT NULL DEFAULT '0',
  `replaced_by` char(36) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `client_ip` varchar(45) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `expires_at` timestamp NOT NULL,
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `created_by` char(36) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `updated_by` char(36) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `deleted_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_refresh_tokens_token_hash` (`token_hash`),
  KEY `fk_refresh_tokens_replaced_by` (`replaced_by`),
  KEY `idx_refresh_tokens_user_id` (`user_id`),
  KEY `idx_refresh_tokens_family_revoked` (`family_id`,`revoked`),
  KEY `idx_refresh_tokens_expires_at` (`expires_at`),
  CONSTRAINT `fk_refresh_tokens_replaced_by` FOREIGN KEY (`replaced_by`) REFERENCES `refresh_tokens` (`id`) ON DELETE SET NULL ON UPDATE RESTRICT,
  CONSTRAINT `fk_refresh_tokens_users` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT,
  CONSTRAINT `chk_refresh_tokens_expires` CHECK ((`expires_at` > `created_at`)),
  CONSTRAINT `chk_refresh_tokens_hash_len` CHECK ((char_length(`token_hash`) >= 60))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
*************************** 1. row ***************************
       Table: user_roles
Create Table: CREATE TABLE `user_roles` (
  `user_id` char(36) COLLATE utf8mb4_unicode_ci NOT NULL,
  `role_id` char(36) COLLATE utf8mb4_unicode_ci NOT NULL,
  `assigned_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `created_by` char(36) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `updated_by` char(36) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `deleted_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`user_id`,`role_id`),
  KEY `idx_user_roles_role_id` (`role_id`),
  CONSTRAINT `fk_user_roles_roles` FOREIGN KEY (`role_id`) REFERENCES `roles` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `fk_user_roles_users` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
```

### 2.3 Función y disparadores (`information_schema.ROUTINES` y `TRIGGERS`)

```text
+----------------+--------------------------+--------------+----------------+
| ROUTINE_SCHEMA | ROUTINE_NAME             | ROUTINE_TYPE | DTD_IDENTIFIER |
+----------------+--------------------------+--------------+----------------+
| iam_db         | fn_count_active_sessions | FUNCTION     | int            |
+----------------+--------------------------+--------------+----------------+

+-------------------------------------+--------------------+--------------------+---------------+
| TRIGGER_NAME                        | EVENT_MANIPULATION | EVENT_OBJECT_TABLE | ACTION_TIMING |
+-------------------------------------+--------------------+--------------------+---------------+
| trg_users_email_lower_before_insert | INSERT             | users              | BEFORE        |
| trg_users_auto_lock_before_update   | UPDATE             | users              | BEFORE        |
+-------------------------------------+--------------------+--------------------+---------------+
```

### 2.4 Permisos por rol (`SHOW GRANTS`)

```text
+-------------------------------------------------------------------------------------+
| Grants for iam_app_role@%                                                           |
+-------------------------------------------------------------------------------------+
| GRANT USAGE ON *.* TO `iam_app_role`@`%`                                            |
| GRANT SELECT, INSERT ON `iam_db`.`outbox` TO `iam_app_role`@`%`                     |
| GRANT SELECT ON `iam_db`.`permissions` TO `iam_app_role`@`%`                        |
| GRANT SELECT, INSERT, UPDATE ON `iam_db`.`refresh_tokens` TO `iam_app_role`@`%`     |
| GRANT SELECT ON `iam_db`.`role_permissions` TO `iam_app_role`@`%`                   |
| GRANT SELECT ON `iam_db`.`roles` TO `iam_app_role`@`%`                              |
| GRANT SELECT, INSERT, UPDATE ON `iam_db`.`user_roles` TO `iam_app_role`@`%`         |
| GRANT SELECT, INSERT, UPDATE ON `iam_db`.`users` TO `iam_app_role`@`%`              |
| GRANT SELECT ON `iam_db`.`v_active_user_roles` TO `iam_app_role`@`%`                |
| GRANT SELECT ON `iam_db`.`v_role_permission_matrix` TO `iam_app_role`@`%`           |
| GRANT EXECUTE ON FUNCTION `iam_db`.`fn_count_active_sessions` TO `iam_app_role`@`%` |
+-------------------------------------------------------------------------------------+

+---------------------------------------------------------------------------+
| Grants for iam_outbox_worker_role@%                                       |
+---------------------------------------------------------------------------+
| GRANT USAGE ON *.* TO `iam_outbox_worker_role`@`%`                        |
| GRANT SELECT, UPDATE ON `iam_db`.`outbox` TO `iam_outbox_worker_role`@`%` |
+---------------------------------------------------------------------------+

+------------------------------------------------------------------------------------------------+
| Grants for iam_audit_readonly_role@%                                                           |
+------------------------------------------------------------------------------------------------+
| GRANT USAGE ON *.* TO `iam_audit_readonly_role`@`%`                                            |
| GRANT SELECT ON `iam_db`.`outbox` TO `iam_audit_readonly_role`@`%`                             |
| GRANT SELECT ON `iam_db`.`permissions` TO `iam_audit_readonly_role`@`%`                        |
| GRANT SELECT ON `iam_db`.`role_permissions` TO `iam_audit_readonly_role`@`%`                   |
| GRANT SELECT ON `iam_db`.`roles` TO `iam_audit_readonly_role`@`%`                              |
| GRANT SELECT ON `iam_db`.`user_roles` TO `iam_audit_readonly_role`@`%`                         |
| GRANT SELECT ON `iam_db`.`v_active_user_roles` TO `iam_audit_readonly_role`@`%`                |
| GRANT SELECT ON `iam_db`.`v_role_permission_matrix` TO `iam_audit_readonly_role`@`%`           |
| GRANT EXECUTE ON FUNCTION `iam_db`.`fn_count_active_sessions` TO `iam_audit_readonly_role`@`%` |
+------------------------------------------------------------------------------------------------+
```

---

## 3. Ejecución completa de `pruebas.sql` (`P1` a `P8`)

Comando ejecutado:

```bash
docker compose exec -T auth-service-db sh -c "mysql --force -t -u iam_verifier iam_db < /tests/pruebas.sql 2>&1"
```

Salida real de la terminal:

```text
+--------------------------------------------------------------------------+
| prueba                                                                   |
+--------------------------------------------------------------------------+
| == P1 CHECK: estado invalido en users (se espera ERROR chk_users_status) |
+--------------------------------------------------------------------------+
ERROR 3819 (HY000) at line 10: Check constraint 'chk_users_status' is violated.
+--------------------------------------------------------------------------------------+
| prueba                                                                               |
+--------------------------------------------------------------------------------------+
| == P2 CHECK: intentos fallidos negativos (se espera ERROR chk_users_failed_attempts) |
+--------------------------------------------------------------------------------------+
ERROR 3819 (HY000) at line 19: Check constraint 'chk_users_failed_attempts' is violated.
+--------------------------------------------------------------------------+
| prueba                                                                   |
+--------------------------------------------------------------------------+
| == P3 UNIQUE: correo duplicado en users (se espera ERROR uq_users_email) |
+--------------------------------------------------------------------------+
ERROR 1062 (23000) at line 29: Duplicate entry 'admin.demo@resicomplex.local' for key 'users.uq_users_email'
+-------------------------------------------------------------------------------------------+
| prueba                                                                                    |
+-------------------------------------------------------------------------------------------+
| == P4 FK: refresh_token con user_id inexistente (se espera ERROR fk_refresh_tokens_users) |
+-------------------------------------------------------------------------------------------+
ERROR 1452 (23000) at line 38: Cannot add or update a child row: a foreign key constraint fails (`iam_db`.`refresh_tokens`, CONSTRAINT `fk_refresh_tokens_users` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT)
+-------------------------------------------------------------------------------------------------------+
| prueba                                                                                                |
+-------------------------------------------------------------------------------------------------------+
| == P5a Permisos NEGADOS: iam_audit_readonly_role intenta leer users.password_hash e insertar en roles |
+-------------------------------------------------------------------------------------------------------+
ERROR 1142 (42000) at line 49: SELECT command denied to user 'iam_verifier'@'localhost' for table 'users'
ERROR 1142 (42000) at line 50: INSERT command denied to user 'iam_verifier'@'localhost' for table 'roles'
+--------------------------------------------------------------------------------------------------+
| prueba                                                                                           |
+--------------------------------------------------------------------------------------------------+
| == P5b Permisos PERMITIDOS: iam_audit_readonly_role consulta la vista segura v_active_user_roles |
+--------------------------------------------------------------------------------------------------+
+-------------------------+-------------------+--------------------+
| email_masked            | role_code         | status             |
+-------------------------+-------------------+--------------------+
| ad***@resicomplex.local | ADMINISTRATOR     | ACTIVE             |
| co***@resicomplex.local | BOARD             | ACTIVE             |
| te***@resicomplex.local | MAINTENANCE_STAFF | ACTIVE             |
| re***@resicomplex.local | PERSON            | ACTIVE             |
| re***@resicomplex.local | PERSON            | PENDING_ACTIVATION |
| po***@resicomplex.local | SECURITY_GUARD    | ACTIVE             |
+-------------------------+-------------------+--------------------+
+----------------------------------------------------------------------------------------------------------+
| prueba                                                                                                   |
+----------------------------------------------------------------------------------------------------------+
| == P5c Minimo privilegio iam_app_role: DELETE fisico negado sobre users (se espera ERROR command denied) |
+----------------------------------------------------------------------------------------------------------+
ERROR 1142 (42000) at line 60: DELETE command denied to user 'iam_verifier'@'localhost' for table 'users'
+---------------------------------------------------------------------------------+
| prueba                                                                          |
+---------------------------------------------------------------------------------+
| == P6 Transaccion con ROLLBACK: failed_attempts regresa a su valor original (1) |
+---------------------------------------------------------------------------------+
+-----------------------------------+-----------------+
| email                             | failed_attempts |
+-----------------------------------+-----------------+
| residente1.demo@resicomplex.local |               1 |
+-----------------------------------+-----------------+
+-----------------------------------+--------------+
| email                             | dentro_de_tx |
+-----------------------------------+--------------+
| residente1.demo@resicomplex.local |            4 |
+-----------------------------------+--------------+
+-----------------------------------+---------------+
| email                             | tras_rollback |
+-----------------------------------+---------------+
| residente1.demo@resicomplex.local |             1 |
+-----------------------------------+---------------+
+-----------------------------------------------------------------------------------------------+
| prueba                                                                                        |
+-----------------------------------------------------------------------------------------------+
| == P7 Transaccion con COMMIT: registro atomico de usuario + asignacion de rol + evento outbox |
+-----------------------------------------------------------------------------------------------+
+-----------------------------------+-----------+----------------+---------------+
| email                             | role_code | event_type     | outbox_status |
+-----------------------------------+-----------+----------------+---------------+
| nuevo.residente@resicomplex.local | PERSON    | UserRegistered | PENDING       |
+-----------------------------------+-----------+----------------+---------------+
+-----------------------------------------------------------+
| prueba                                                    |
+-----------------------------------------------------------+
| == P8 Disparador BR-02 y funcion fn_count_active_sessions |
+-----------------------------------------------------------+
+-----------------------------------+--------+-----------------+---------------------------+
| email                             | status | failed_attempts | bloqueado_automaticamente |
+-----------------------------------+--------+-----------------+---------------------------+
| residente1.demo@resicomplex.local | LOCKED |               5 |                         1 |
+-----------------------------------+--------+-----------------+---------------------------+
+--------------------------------------+------------------+
| user_id                              | sesiones_activas |
+--------------------------------------+------------------+
| 30000000-0000-4000-8000-000000000003 |                1 |
+--------------------------------------+------------------+
```
