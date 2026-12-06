# Evidencia real de ejecución desde cero — `03-units-service` (`units-service-db`)

> **Responsable:** `@AlexandraVargass` · **Guía 2 (RAP 593107 — Artefactos D6 y D7)**  
> **Motor ejecutado:** MySQL `8.0.46` (`image: mysql:8.0`, contenedor `units-service-db`, puerto `3313:3306`)  
> Toda la salida siguiente es **copia literal sin editar** de la terminal al reproducir el entorno desde volumen vacío.

---

## 1. Ejecución limpia desde cero (`down -v` → `up -d` → `ps` → `logs` de V1 a V4)

Comandos ejecutados en `09-microservices/services/03-units-service/`:

```powershell
Copy-Item .env.example .env -Force
docker compose down -v
docker compose up -d
docker compose ps
docker compose logs units-service-db | Select-String -Pattern "initdb.d|ERROR|ready for connections"
```

Salida real:

```text
 Network 03-units-service_default Creating 
 Volume 03-units-service_units-service-datos Creating 
 Volume 03-units-service_units-service-datos Created 
 Network 03-units-service_default Created 
 Container units-service-db Creating 
 Container units-service-db Created 
 Container units-service-db Starting 
 Container units-service-db Started 

NAME               IMAGE       COMMAND                  SERVICE            CREATED          STATUS                    PORTS
units-service-db   mysql:8.0   "docker-entrypoint.s…"   units-service-db   39 seconds ago   Up 38 seconds (healthy)   0.0.0.0:3313->3306/tcp, [::]:3313->3306/tcp

units-service-db  | 2026-12-06T21:17:06.173435Z 0 [System] [MY-011323] [Server] X Plugin ready for connections. Socket: /var/run/mysqld/mysqlx.sock
units-service-db  | 2026-12-06T21:17:06.174270Z 0 [System] [MY-010931] [Server] /usr/sbin/mysqld: ready for connections. Version: '8.0.46'  socket: '/var/run/mysqld/mysqld.sock'  port: 0  MySQL Community Server - GPL.
units-service-db  | 2026-12-06 21:17:14+00:00 [Note] [Entrypoint]: /usr/local/bin/docker-entrypoint.sh: running /docker-entrypoint-initdb.d/V1__create_schema.sql
units-service-db  | 2026-12-06 21:17:14+00:00 [Note] [Entrypoint]: /usr/local/bin/docker-entrypoint.sh: running /docker-entrypoint-initdb.d/V2__constraints_indexes.sql
units-service-db  | 2026-12-06 21:17:17+00:00 [Note] [Entrypoint]: /usr/local/bin/docker-entrypoint.sh: running /docker-entrypoint-initdb.d/V3__security_roles.sql
units-service-db  | 2026-12-06 21:17:17+00:00 [Note] [Entrypoint]: /usr/local/bin/docker-entrypoint.sh: running /docker-entrypoint-initdb.d/V4__seed.sql
units-service-db  | 2026-12-06T21:17:22.146908Z 0 [System] [MY-011323] [Server] X Plugin ready for connections. Bind-address: '::' port: 33060, socket: /var/run/mysqld/mysqlx.sock
units-service-db  | 2026-12-06T21:17:22.147158Z 0 [System] [MY-010931] [Server] /usr/sbin/mysqld: ready for connections. Version: '8.0.46'  socket: '/var/run/mysqld/mysqld.sock'  port: 3306  MySQL Community Server - GPL.
```

---

## 2. Inspección de objetos creados (equivalentes en MySQL 8.0 a `\dt`, `\dv`, `\d`, `\df`, triggers y `\dp`)

Comandos ejecutados:

```sql
SHOW FULL TABLES FROM units_db;
SHOW CREATE TABLE units_db.commercial_establishments\G
SHOW CREATE TABLE units_db.unit_occupancies\G
SELECT ROUTINE_SCHEMA, ROUTINE_NAME, ROUTINE_TYPE, DATA_TYPE FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA = 'units_db';
SELECT TRIGGER_NAME, EVENT_MANIPULATION, EVENT_OBJECT_TABLE, ACTION_TIMING FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA = 'units_db';
SHOW GRANTS FOR 'units_app_role';
SHOW GRANTS FOR 'units_readonly_role';
```

### 2.1 Tablas base y vistas (`SHOW FULL TABLES` — equivalente a `\dt` y `\dv`)

```text
+---------------------------+------------+
| Tables_in_units_db        | Table_type |
+---------------------------+------------+
| commercial_establishments | BASE TABLE |
| outbox                    | BASE TABLE |
| person_phones             | BASE TABLE |
| persons                   | BASE TABLE |
| unit_occupancies          | BASE TABLE |
| units                     | BASE TABLE |
| v_active_units_directory  | VIEW       |
+---------------------------+------------+
```

### 2.2 Estructura y restricciones de ≥ 2 tablas (`SHOW CREATE TABLE` — equivalente a `\d`)

```text
*************************** 1. row ***************************
       Table: commercial_establishments
Create Table: CREATE TABLE `commercial_establishments` (
  `id` char(36) COLLATE utf8mb4_unicode_ci NOT NULL,
  `unit_id` char(36) COLLATE utf8mb4_unicode_ci NOT NULL,
  `business_name` varchar(150) COLLATE utf8mb4_unicode_ci NOT NULL,
  `business_type` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `opening_time` time NOT NULL,
  `closing_time` time NOT NULL,
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `created_by` char(36) COLLATE utf8mb4_unicode_ci NOT NULL,
  `updated_by` char(36) COLLATE utf8mb4_unicode_ci NOT NULL,
  `deleted_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_commercial_establishments_unit_id` (`unit_id`),
  KEY `idx_commercial_establishments_deleted_at` (`deleted_at`),
  CONSTRAINT `fk_commercial_establishments_units` FOREIGN KEY (`unit_id`) REFERENCES `units` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `chk_commercial_establishments_hours` CHECK ((`closing_time` > `opening_time`))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
*************************** 1. row ***************************
       Table: unit_occupancies
Create Table: CREATE TABLE `unit_occupancies` (
  `id` char(36) COLLATE utf8mb4_unicode_ci NOT NULL,
  `person_id` char(36) COLLATE utf8mb4_unicode_ci NOT NULL,
  `unit_id` char(36) COLLATE utf8mb4_unicode_ci NOT NULL,
  `occupancy_type` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `status` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'ACTIVE',
  `start_date` date NOT NULL,
  `end_date` date DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `created_by` char(36) COLLATE utf8mb4_unicode_ci NOT NULL,
  `updated_by` char(36) COLLATE utf8mb4_unicode_ci NOT NULL,
  `deleted_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_unit_occupancies_person_unit_start` (`person_id`,`unit_id`,`start_date`),
  KEY `idx_unit_occupancies_unit_status` (`unit_id`,`status`),
  KEY `idx_unit_occupancies_person_status` (`person_id`,`status`),
  CONSTRAINT `fk_unit_occupancies_persons` FOREIGN KEY (`person_id`) REFERENCES `persons` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `chk_unit_occupancies_dates` CHECK (((`end_date` is null) or (`end_date` >= `start_date`))),
  CONSTRAINT `chk_unit_occupancies_status` CHECK ((`status` in (_utf8mb4'ACTIVE',_utf8mb4'INACTIVE'))),
  CONSTRAINT `chk_unit_occupancies_type` CHECK ((`occupancy_type` in (_utf8mb4'OWNER',_utf8mb4'TENANT')))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
```

### 2.3 Funciones y disparadores (`ROUTINES` y `TRIGGERS` — equivalente a `\df` y lista de disparadores)

```text
+----------------+-----------------------------+--------------+-----------+
| ROUTINE_SCHEMA | ROUTINE_NAME                | ROUTINE_TYPE | DATA_TYPE |
+----------------+-----------------------------+--------------+-----------+
| units_db       | fn_active_occupants_by_unit | FUNCTION     | int       |
+----------------+-----------------------------+--------------+-----------+
+---------------------------+--------------------+--------------------+---------------+
| TRIGGER_NAME              | EVENT_MANIPULATION | EVENT_OBJECT_TABLE | ACTION_TIMING |
+---------------------------+--------------------+--------------------+---------------+
| trg_units_before_update   | UPDATE             | units              | BEFORE        |
| trg_persons_before_update | UPDATE             | persons            | BEFORE        |
+---------------------------+--------------------+--------------------+---------------+
```

### 2.4 Permisos por objeto de cada rol (`SHOW GRANTS` — equivalente a `\dp`)

```text
+------------------------------------------------------------------------------------------------+
| Grants for units_app_role@%                                                                    |
+------------------------------------------------------------------------------------------------+
| GRANT USAGE ON *.* TO `units_app_role`@`%`                                                     |
| GRANT SELECT, INSERT, UPDATE ON `units_db`.`commercial_establishments` TO `units_app_role`@`%` |
| GRANT SELECT, INSERT, UPDATE ON `units_db`.`outbox` TO `units_app_role`@`%`                    |
| GRANT SELECT, INSERT, UPDATE ON `units_db`.`person_phones` TO `units_app_role`@`%`             |
| GRANT SELECT, INSERT, UPDATE ON `units_db`.`persons` TO `units_app_role`@`%`                   |
| GRANT SELECT, INSERT, UPDATE ON `units_db`.`unit_occupancies` TO `units_app_role`@`%`          |
| GRANT SELECT, INSERT, UPDATE ON `units_db`.`units` TO `units_app_role`@`%`                     |
| GRANT SELECT ON `units_db`.`v_active_units_directory` TO `units_app_role`@`%`                  |
| GRANT EXECUTE ON FUNCTION `units_db`.`fn_active_occupants_by_unit` TO `units_app_role`@`%`     |
+------------------------------------------------------------------------------------------------+
+------------------------------------------------------------------------------------+
| Grants for units_readonly_role@%                                                   |
+------------------------------------------------------------------------------------+
| GRANT USAGE ON *.* TO `units_readonly_role`@`%`                                    |
| GRANT SELECT ON `units_db`.`v_active_units_directory` TO `units_readonly_role`@`%` |
+------------------------------------------------------------------------------------+
```

---

## 3. Salida completa de `db/tests/pruebas.sql`

Comando ejecutado:

```powershell
docker compose exec -T units-service-db sh -c 'mysql --force -t -u units_verifier units_db < /tests/pruebas.sql 2>&1'
```

Salida real completa:

```text
+---------------------------------------------------------------------------------+
| prueba                                                                          |
+---------------------------------------------------------------------------------+
| == P1 Violacion CHECK: unit_type invalido (se espera ERROR chk_units_unit_type) |
+---------------------------------------------------------------------------------+
ERROR 3819 (HY000) at line 14: Check constraint 'chk_units_unit_type' is violated.
+-------------------------------------------------------------------------------------+
| prueba                                                                              |
+-------------------------------------------------------------------------------------+
| == P2 Violacion UNIQUE: unit_number repetido (se espera ERROR uq_units_unit_number) |
+-------------------------------------------------------------------------------------+
ERROR 1062 (23000) at line 22: Duplicate entry 'Apto 101' for key 'units.uq_units_unit_number'
+--------------------------------------------------------------------------------------------------------------------------+
| prueba                                                                                                                   |
+--------------------------------------------------------------------------------------------------------------------------+
| == P3 Violacion FK: unidad inexistente en establecimiento comercial (se espera ERROR fk_commercial_establishments_units) |
+--------------------------------------------------------------------------------------------------------------------------+
ERROR 1452 (23000) at line 30: Cannot add or update a child row: a foreign key constraint fails (`units_db`.`commercial_establishments`, CONSTRAINT `fk_commercial_establishments_units` FOREIGN KEY (`unit_id`) REFERENCES `units` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT)
+-----------------------------------------------------------------------------------------------------------------+
| prueba                                                                                                          |
+-----------------------------------------------------------------------------------------------------------------+
| == P4 Violacion CHECK: hora de cierre anterior a apertura (se espera ERROR chk_commercial_establishments_hours) |
+-----------------------------------------------------------------------------------------------------------------+
ERROR 3819 (HY000) at line 39: Check constraint 'chk_commercial_establishments_hours' is violated.
+-------------------------------------------------------------------------------------------------------------+
| prueba                                                                                                      |
+-------------------------------------------------------------------------------------------------------------+
| == P5a Permisos NEGADOS con SET ROLE units_readonly_role (se esperan 2 ERROR command denied en tablas base) |
+-------------------------------------------------------------------------------------------------------------+
ERROR 1142 (42000) at line 49: INSERT command denied to user 'units_verifier'@'localhost' for table 'units'
ERROR 1142 (42000) at line 55: SELECT command denied to user 'units_verifier'@'localhost' for table 'persons'
+----------------------------------------------------------------------------+
| prueba                                                                     |
+----------------------------------------------------------------------------+
| == P5b Permiso PERMITIDO con units_readonly_role: lectura de vista sin PII |
+----------------------------------------------------------------------------+
+-------------+-------------+-------------+--------------------------+------------------+
| unit_number | unit_type   | unit_status | business_name            | active_occupants |
+-------------+-------------+-------------+--------------------------+------------------+
| Apto 101    | RESIDENTIAL | OCCUPIED    | NULL                     |                1 |
| Apto 102    | RESIDENTIAL | VACANT      | NULL                     |                0 |
| Apto 201    | RESIDENTIAL | OCCUPIED    | NULL                     |                1 |
| Local 01    | COMMERCIAL  | OCCUPIED    | Panaderia Trigo Dorado   |                1 |
| Local 02    | COMMERCIAL  | OCCUPIED    | Drogueria Salud Total    |                1 |
| Local 03    | COMMERCIAL  | OCCUPIED    | Minimarket La Esquina    |                1 |
| Local 04    | COMMERCIAL  | OCCUPIED    | Peluqueria Estilo Urbano |                0 |
| Local 05    | COMMERCIAL  | VACANT      | Papeleria Punto Escolar  |                0 |
+-------------+-------------+-------------+--------------------------+------------------+
+-------------------------------------------------------------------------------------------------------------+
| prueba                                                                                                      |
+-------------------------------------------------------------------------------------------------------------+
| == P5c Regreso a units_app_role y prueba de DELETE fisico prohibido (se espera ERROR DELETE command denied) |
+-------------------------------------------------------------------------------------------------------------+
ERROR 1142 (42000) at line 64: DELETE command denied to user 'units_verifier'@'localhost' for table 'units'
+-------------------------------------------------------------------------------+
| prueba                                                                        |
+-------------------------------------------------------------------------------+
| == P6 Transaccion con ROLLBACK: el estado de Apto 102 vuelve intacto a VACANT |
+-------------------------------------------------------------------------------+
+-------------+----------------+
| unit_number | estado_inicial |
+-------------+----------------+
| Apto 102    | VACANT         |
+-------------+----------------+
+-------------+-----------------------+
| unit_number | estado_en_transaccion |
+-------------+-----------------------+
| Apto 102    | OCCUPIED              |
+-------------+-----------------------+
+-------------+----------------------+
| unit_number | estado_tras_rollback |
+-------------+----------------------+
| Apto 102    | VACANT               |
+-------------+----------------------+
+-----------------------------------------------------------------------------------------------+
| prueba                                                                                        |
+-----------------------------------------------------------------------------------------------+
| == P7 Transaccion atomica con COMMIT: nueva unidad Apto 301 + evento UnitRegistered en outbox |
+-----------------------------------------------------------------------------------------------+
+-------------+----------------+---------------+
| unit_number | event_type     | outbox_status |
+-------------+----------------+---------------+
| Apto 301    | UnitRegistered | PENDING       |
+-------------+----------------+---------------+
+--------------------------------------------------------------------------------------+
| prueba                                                                               |
+--------------------------------------------------------------------------------------+
| == P8 Verificacion de disparador BEFORE UPDATE y funcion fn_active_occupants_by_unit |
+--------------------------------------------------------------------------------------+
+-----------+----------------------------+
| resultado | ocupantes_activos_apto_101 |
+-----------+----------------------------+
|         0 |                          1 |
+-----------+----------------------------+
+-------------+---------------+------------------------------+
| unit_number | block_tower   | trigger_actualizo_updated_at |
+-------------+---------------+------------------------------+
| Apto 101    | Torre A Norte |                            1 |
+-------------+---------------+------------------------------+
```
