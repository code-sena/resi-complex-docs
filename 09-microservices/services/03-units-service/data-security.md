# Políticas de seguridad, roles y datos personales — `03-units-service` y `04-people-service`

> **Responsable:** `@AlexandraVargass` · **Guía 1 (RAP 593101 — Artefactos D4 y D5)**  
> **Bases de datos cubiertas:** `units_db` (`units`, `commercial_establishments`, `outbox`) y `people_db` (`persons`, `person_phones`, `unit_occupancies`, `outbox`) · **Motor:** MySQL 8.0  
> **Marco normativo:** Ley 1581 de 2012 (Protección de Datos Personales — Colombia) y Decreto 1377 de 2013

---

## D4. Políticas de seguridad por principio (CIA)

Se definen **6 políticas concretas** (2 de Integridad, 2 de Confidencialidad y 2 de Disponibilidad) vinculadas directamente a las tablas y columnas del alcance asignado:

| # | Principio | Política | Medida concreta sobre tablas / columnas del servicio |
|---|---|---|---|
| **P1** | **Integridad** | Integridad referencial y reglas de dominio en BD | Aplicación obligatoria de llaves primarias `CHAR(36)`, llaves foráneas internas con `ON DELETE` explícito (`fk_commercial_establishments_units` `RESTRICT`, `fk_unit_occupancies_persons` `RESTRICT`, `fk_person_phones_persons` `CASCADE`), unicidades (`uq_units_unit_number`, `uq_commercial_establishments_unit_id`, `uq_persons_document_number`, `uq_persons_email`, `uq_person_phones_person_number`) y `CHECK` (`chk_units_unit_type`, `chk_units_status`, `chk_commercial_establishments_hours`, `chk_persons_document_type`, `chk_persons_person_type`, `chk_unit_occupancies_dates`). |
| **P2** | **Integridad** | Atomicidad transaccional, auditoría y borrado lógico | Toda operación de escritura que modifique `units`, `commercial_establishments`, `persons`, `person_phones` o `unit_occupancies` e inserte un evento en `outbox` se ejecuta dentro de una única transacción ACID (`InnoDB`). Se prohíbe `DELETE` físico desde la aplicación: las bajas se registran en `deleted_at` y cada cambio queda atribuido en `created_by` y `updated_by` (inyectados desde el header verificado `X-User-Id`). |
| **P3** | **Confidencialidad** | Cifrado en tránsito (TLS) y credenciales delegadas con hash y sal | Todo el tráfico hacia los endpoints REST (`/api/v1/units/**`, `/api/v1/persons/**`) y la conexión JDBC hacia MySQL 8.0 (`units_db` y `people_db`) viajan obligatoriamente cifrados con **TLS 1.3** (`sslMode=VERIFY_IDENTITY` en producción). **Credenciales:** `03-units-service` y `04-people-service` **no almacenan contraseñas**; la autenticación se delega exclusivamente a `02-auth-service` (`iam_db.users.password_hash`), donde se protegen con **hash criptográfico unidireccional y sal única (`BCrypt`, costo ≥ 12)**, nunca con cifrado reversible. |
| **P4** | **Confidencialidad** | Protección de datos personales en reposo y mínimo privilegio | Las columnas personales de `persons` (`document_number`, `email`, `first_name`, `last_name`) y `person_phones` (`phone_number`) se protegen con cifrado en reposo a nivel de tablespace/volumen InnoDB (`ENCRYPTION='Y'` / cifrado de volumen gestionado), enmascaramiento en logs y vistas de reporte (ej. `***0036`, `l***@dominio.com`) y separación estricta de credenciales de base de datos por rol (el usuario de la aplicación no tiene permisos DDL). |
| **P5** | **Disponibilidad** | Respaldos automáticos con RPO ≤ 1 hora y copia externa | Se ejecutan respaldos lógicos completos diarios con `mysqldump --single-transaction --routines --triggers` sobre `units_db` y `people_db`, complementados con archivado de *binary logs* (`binlog`) cada hora para garantizar un RPO ≤ 1 hora. Las copias se almacenan cifradas en una ubicación externa al servidor de base de datos (almacenamiento de objetos separado) con retención de 30 días. |
| **P6** | **Disponibilidad** | Pruebas periódicas de restauración y continuidad operativa | Al menos **una vez al mes** (y antes de cada cambio mayor de esquema) se ejecuta una **prueba real de restauración** del último respaldo en un contenedor MySQL 8 aislado, verificando conteos de filas, integridad de llaves foráneas y tiempo de recuperación (RTO ≤ 2 horas). El resultado de cada prueba se registra en el runbook operativo. |

---

## D5. Matriz de roles y tratamiento de datos personales

### 5.1 Matriz de roles contra el 100 % de las tablas (mínimo privilegio)

El usuario con el que se conecta la aplicación en tiempo de ejecución (`units_people_app`) está **separado** del usuario de migraciones (`units_people_migrator`) y **carece de permisos DDL** (`CREATE`, `ALTER`, `DROP`) y de `DELETE` físico.

| Rol de BD | `units` | `commercial_establishments` | `persons` | `person_phones` | `unit_occupancies` | `outbox` | Permisos DDL (`CREATE/ALTER/DROP`) |
|---|---|---|---|---|---|---|---|
| **`units_people_app`** *(aplicación en ejecución)* | `SELECT`, `INSERT`, `UPDATE` *(borrado lógico vía `deleted_at`)* | `SELECT`, `INSERT`, `UPDATE` *(borrado lógico)* | `SELECT`, `INSERT`, `UPDATE` *(borrado lógico)* | `SELECT`, `INSERT`, `UPDATE` *(borrado lógico)* | `SELECT`, `INSERT`, `UPDATE` *(borrado lógico)* | `SELECT`, `INSERT`, `UPDATE` *(estado `PUBLISHED`/`FAILED`)* | **Ninguno** |
| **`units_people_readonly`** *(reportes y analítica)* | `SELECT` *(solo filas `deleted_at IS NULL` vía vista)* | `SELECT` *(vía vista)* | **Ninguno** sobre tabla base *(solo `SELECT` en vista agregada sin PII)* | **Ninguno** | `SELECT` *(solo `unit_id`, `occupancy_type`, `status` vía vista)* | **Ninguno** | **Ninguno** |
| **`units_people_audit`** *(auditoría y cumplimiento)* | `SELECT` | `SELECT` | `SELECT` *(campos PII enmascarados salvo orden autorizada)* | `SELECT` *(enmascarado)* | `SELECT` | `SELECT` | **Ninguno** |
| **`units_people_migrator`** *(solo pipeline Flyway/DDL)* | DDL completo (`CREATE`, `ALTER`, `INDEX`) | DDL completo | DDL completo | DDL completo | DDL completo | DDL completo | **Sí** *(exclusivamente en ventana controlada de migración)* |

### 5.2 Tratamiento de datos personales (Ley 1581 de 2012 — Colombia)

Todas las columnas con datos personales pertenecen a `04-people-service` (`persons` y `person_phones`); `03-units-service` (`units`, `commercial_establishments`) no almacena datos personales identificables de personas naturales.

| Tabla y columna personal | Clasificación | Finalidad explícita | Autorización del titular | Plazo de conservación | Quién accede | Medida de protección técnica |
|---|---|---|---|---|---|---|
| `persons.first_name`, `persons.last_name` | Dato personal identificativo | Identificar al residente, propietario o comerciante para gestión administrativa del conjunto (`FR21`) | Previa, expresa e informada al registrar el perfil en administración (`HU-PPL-001`) | Vigencia de la ocupación (`unit_occupancies`) + 5 años legales de archivo de propiedad horizontal | `ADMINISTRATOR` (completo), propio titular (`:own`), `units_people_app` | TLS 1.3 en tránsito, cifrado en reposo, acceso filtrado por rol y `:own` (`BR-07`) |
| `persons.document_type`, `persons.document_number` | Dato personal semiprivado | Verificación inequívoca de identidad del propietario/arrendatario y prevención de duplicados | Previa, expresa e informada con aviso de privacidad de Ley 1581 | Vigencia de la relación + plazo legal de conservación contable/contractual (5 años) | `ADMINISTRATOR` y proceso de registro (`units_people_app`); oculto para reportes | TLS 1.3, cifrado en reposo, enmascaramiento en logs/auditoría (`***0036`), prohibido exponer en vistas de reporte |
| `persons.email` | Dato personal semiprivado | Envío de notificaciones operativas, estados de cuenta y comunicaciones oficiales del conjunto (`FR11`) | Previa e informada; el titular puede solicitar actualización o rectificación | Mientras el titular tenga vínculo activo; anonimización tras vencer el plazo legal de retención | `ADMINISTRATOR`, titular (`:own`), `communications-service` vía API/evento | TLS 1.3, cifrado en reposo, enmascaramiento en logs, sin exposición a otros residentes |
| `person_phones.phone_number` | Dato personal semiprivado | Contacto rápido ante emergencias, entrega de correspondencia y novedades de mantenimiento | Previa e informada al registrar teléfonos de contacto | Mientras la persona esté activa; baja lógica inmediata (`deleted_at`) al revocar o cambiar número | `ADMINISTRATOR`, `SECURITY_GUARD` (solo consultas operativas autorizadas), titular (`:own`) | TLS 1.3, cifrado en reposo, mínimo privilegio por rol, sin exportación masiva |
