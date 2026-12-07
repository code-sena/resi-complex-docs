# Evidencia de Ejecución desde Cero — `09-access-control-service` (`access_control_db`)

> **Microservicio:** `09-access-control-service` (`resi-complex`)  
> **Responsable:** `@julianlp-hub`  
> **Motor:** MySQL `8.0.40` en Docker (`access-control-db`)  
> **Guía:** G2 · RAP 593107 (Artefactos D6 y D7)

Todas las salidas mostradas a continuación son **salidas reales copiadas directamente de la terminal** tras destruir el volumen (`docker compose down -v`) y recrear la base de datos desde cero.

---

## 1. Ejecución limpia desde cero (`V1` a `V4` sin errores)

```text
$ cp .env.example .env
$ docker compose down -v
 Container access-control-db Stopping
 Container access-control-db Stopped
 Container access-control-db Removing
 Container access-control-db Removed
 Network 09-access-control-service_default Removing
 Volume 09-access-control-service_access-control-datos Removing
 Volume 09-access-control-service_access-control-datos Removed
 Network 09-access-control-service_default Removed

$ docker compose up -d --wait
 Network 09-access-control-service_default Creating
 Network 09-access-control-service_default Created
 Volume 09-access-control-service_access-control-datos Creating
 Volume 09-access-control-service_access-control-datos Created
 Container access-control-db Creating
 Container access-control-db Created
 Container access-control-db Starting
 Container access-control-db Started
 Container access-control-db Waiting
 Container access-control-db Healthy

$ docker compose logs access-control-db | Select-String -Pattern "initdb.d|ERROR"
access-control-db  | 2026-12-05 15:43:41+00:00 [Note] [Entrypoint]: /usr/local/bin/docker-entrypoint.sh: running /docker-entrypoint-initdb.d/V1__create_schema.sql
access-control-db  | 2026-12-05 15:43:42+00:00 [Note] [Entrypoint]: /usr/local/bin/docker-entrypoint.sh: running /docker-entrypoint-initdb.d/V2__constraints_indexes.sql
access-control-db  | 2026-12-05 15:43:42+00:00 [Note] [Entrypoint]: /usr/local/bin/docker-entrypoint.sh: running /docker-entrypoint-initdb.d/V3__security_roles.sql
access-control-db  | 2026-12-05 15:43:43+00:00 [Note] [Entrypoint]: /usr/local/bin/docker-entrypoint.sh: running /docker-entrypoint-initdb.d/V4__seed.sql
```

---

## 2. Verificación de objetos creados (tablas, vistas, estructura y trigger)

```text
$ docker compose exec -T access-control-db mysql -uroot -p$MYSQL_ROOT_PASSWORD access_control_db -e "SHOW FULL TABLES; DESCRIBE visits; DESCRIBE correspondence; SHOW TRIGGERS\G"

Tables_in_access_control_db	Table_type
access_zones	BASE TABLE
correspondence	BASE TABLE
v_active_visits	VIEW
v_pending_correspondence	VIEW
visit_access_zones	BASE TABLE
visitor_preauthorizations	BASE TABLE
visitor_vehicles	BASE TABLE
visits	BASE TABLE

-- DESCRIBE visits
Field	Type	Null	Key	Default	Extra
id	char(36)	NO	PRI	NULL
unit_id	char(36)	NO	MUL	NULL
preauthorization_id	char(36)	YES	MUL	NULL
logged_by	char(36)	NO		NULL
visitor_name	varchar(150)	NO		NULL
document_number	varchar(30)	NO		NULL
visitor_type	varchar(20)	NO		NULL
entry_at	timestamp	NO		CURRENT_TIMESTAMP	DEFAULT_GENERATED
exit_at	timestamp	YES		NULL
status	varchar(20)	NO	MUL	ACTIVE
created_at	timestamp	NO		CURRENT_TIMESTAMP	DEFAULT_GENERATED
updated_at	timestamp	NO		CURRENT_TIMESTAMP	DEFAULT_GENERATED on update CURRENT_TIMESTAMP
created_by	char(36)	NO		NULL
updated_by	char(36)	YES		NULL
deleted_at	timestamp	YES		NULL

-- DESCRIBE correspondence
Field	Type	Null	Key	Default	Extra
id	char(36)	NO	PRI	NULL
unit_id	char(36)	NO	MUL	NULL
logged_by	char(36)	NO		NULL
delivered_to	char(36)	YES		NULL
recipient_name	varchar(150)	NO		NULL
package_type	varchar(30)	NO		NULL
courier_name	varchar(80)	YES		NULL
description	varchar(200)	YES		NULL
pickup_pin_hash	varchar(100)	NO		NULL
status	varchar(20)	NO		PENDING_PICKUP
received_at	timestamp	NO		CURRENT_TIMESTAMP	DEFAULT_GENERATED
delivered_at	timestamp	YES		NULL
created_at	timestamp	NO		CURRENT_TIMESTAMP	DEFAULT_GENERATED
updated_at	timestamp	NO		CURRENT_TIMESTAMP	DEFAULT_GENERATED on update CURRENT_TIMESTAMP
created_by	char(36)	NO		NULL
updated_by	char(36)	YES		NULL
deleted_at	timestamp	YES		NULL

-- SHOW TRIGGERS\G
*************************** 1. row ***************************
             Trigger: trg_visits_before_update
               Event: UPDATE
               Table: visits
           Statement: BEGIN
    IF NEW.status = 'COMPLETED' AND NEW.exit_at IS NULL THEN
        SET NEW.exit_at = CURRENT_TIMESTAMP;
    END IF;
    SET NEW.updated_at = CURRENT_TIMESTAMP;
END
              Timing: BEFORE
```

---

## 3. Ejecución completa de `db/tests/pruebas.sql`

```text
$ docker compose exec -T access-control-db sh -c "mysql --force -uroot -p$MYSQL_ROOT_PASSWORD access_control_db < /tests/pruebas.sql 2>&1"

prueba
== P1 CHECK: visitor_type invalido (se espera ERROR chk_visits_visitor_type)
ERROR 3819 (HY000) at line 9: Check constraint 'chk_visits_visitor_type' is violated.
prueba
== P2 CHECK: exit_at anterior a entry_at (se espera ERROR chk_visits_exit_at)
ERROR 3819 (HY000) at line 13: Check constraint 'chk_visits_exit_at' is violated.
prueba
== P3 UNIQUE: zone_code repetido (se espera ERROR uq_access_zones_zone_code)
ERROR 1062 (23000) at line 17: Duplicate entry 'TORRE-A' for key 'access_zones.uq_access_zones_zone_code'
prueba
== P4 FK: vehiculo con visit_id inexistente (se espera ERROR fk_visitor_vehicles_visits)
ERROR 1452 (23000) at line 21: Cannot add or update a child row: a foreign key constraint fails (`access_control_db`.`visitor_vehicles`, CONSTRAINT `fk_visitor_vehicles_visits` FOREIGN KEY (`visit_id`) REFERENCES `visits` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT)
prueba
== P5 CHECK: estado invalido en correspondence (se espera ERROR chk_correspondence_status)
ERROR 3819 (HY000) at line 25: Check constraint 'chk_correspondence_status' is violated.
prueba
== P6 Permisos definidos en roles (SHOW GRANTS)
Grants for access_control_app@%
GRANT USAGE ON *.* TO `access_control_app`@`%`
GRANT SELECT ON `access_control_db`.`access_zones` TO `access_control_app`@`%`
GRANT SELECT, INSERT, UPDATE ON `access_control_db`.`correspondence` TO `access_control_app`@`%`
GRANT SELECT ON `access_control_db`.`v_active_visits` TO `access_control_app`@`%`
GRANT SELECT ON `access_control_db`.`v_pending_correspondence` TO `access_control_app`@`%`
GRANT SELECT, INSERT, UPDATE, DELETE ON `access_control_db`.`visit_access_zones` TO `access_control_app`@`%`
GRANT SELECT, INSERT, UPDATE ON `access_control_db`.`visitor_preauthorizations` TO `access_control_app`@`%`
GRANT SELECT, INSERT, UPDATE ON `access_control_db`.`visitor_vehicles` TO `access_control_app`@`%`
GRANT SELECT, INSERT, UPDATE ON `access_control_db`.`visits` TO `access_control_app`@`%`
Grants for access_control_readonly@%
GRANT USAGE ON *.* TO `access_control_readonly`@`%`
GRANT SELECT ON `access_control_db`.`access_zones` TO `access_control_readonly`@`%`
GRANT SELECT ON `access_control_db`.`v_active_visits` TO `access_control_readonly`@`%`
GRANT SELECT ON `access_control_db`.`v_pending_correspondence` TO `access_control_readonly`@`%`
prueba
== P7 Transaccion con ROLLBACK: status de preautorizacion permanece igual
id	status
20000000-0000-0000-0000-000000000003	PENDING
id	status
20000000-0000-0000-0000-000000000003	USED
id	status
20000000-0000-0000-0000-000000000003	PENDING
prueba
== P8 Transaccion con COMMIT: visita + vehiculo + zona autorizada en una sola transaccion
visit_id	visitor_name	masked_document	plate_number
30000000-0000-0000-0000-000000000006	Andres Salazar	****1003	HJK555
prueba
== P9 Disparador trg_visits_before_update: al pasar a COMPLETED asigna exit_at automaticamente
id	status	exit_at
30000000-0000-0000-0000-000000000003	ACTIVE	NULL
id	status	exit_at_asignado
30000000-0000-0000-0000-000000000003	COMPLETED	1
```

---

## 4. Prueba en vivo de permisos con el rol `access_control_readonly` (operaciones negadas y permitida)

Se creó un usuario temporal `ro_test` con rol por defecto `access_control_readonly` (eliminado inmediatamente después de la prueba):

```text
-- Operacion negada 1: leer tabla base visits (contiene document_number sin enmascarar)
ERROR 1142 (42000) at line 1: SELECT command denied to user 'ro_test'@'localhost' for table 'visits'

-- Operacion negada 2: insertar en access_zones
ERROR 1142 (42000) at line 1: INSERT command denied to user 'ro_test'@'localhost' for table 'access_zones'

-- Operacion permitida: consultar vista v_active_visits (documento enmascarado)
visit_id	visitor_name	masked_document	plate_number
30000000-0000-0000-0000-000000000001	Carlos Mendoza	****1001	KLM123
30000000-0000-0000-0000-000000000002	Laura Quintero	****1002	QWE456
30000000-0000-0000-0000-000000000006	Andres Salazar	****1003	HJK555
```
