# Políticas de Seguridad, Roles y Datos Personales — `09-access-control-service`

> **Microservicio:** `09-access-control-service` (`access_control_db`)  
> **Responsable:** `@julianlp-hub`  
> **Motor:** MySQL 8.0 (`InnoDB`)  
> **Guía:** G1 · RAP 593101 (Artefactos D4 y D5)

---

## 1. Políticas de seguridad por principio (D4)

| # | Principio | Política | Medida concreta aplicada sobre tablas/columnas de `access_control_db` |
|---|---|---|---|
| **P1** | **Integridad** | Integridad referencial interna y de dominio en portería | Todas las relaciones internas aplican FK con nombre (`fk_visitor_vehicles_visits`, `fk_visits_visitor_preauthorizations`, `fk_visit_access_zones_*`) y restricciones `CHECK` (`chk_visits_exit_at`, `chk_visits_status`, `chk_correspondence_delivered_at`, `chk_correspondence_status`) que impiden registrar salidas anteriores al ingreso o estados inválidos. |
| **P2** | **Integridad** | Trazabilidad inmutable y borrado lógico obligatorio | Ningún rol operativo tiene permiso `DELETE` físico sobre `visits`, `visitor_preauthorizations` o `correspondence`; las bajas se registran llenando `deleted_at` y conservando `created_by` y `updated_by` para auditoría de incidentes en el conjunto. |
| **P3** | **Confidencialidad** | Protección del PIN de entrega con hash y sal (nunca texto plano ni cifrado reversible) | La columna `correspondence.pickup_pin_hash` almacena únicamente el **hash con sal (`BCrypt`)** del PIN de 4 dígitos (`BR-14`); el PIN en claro solo se notifica al residente autorizado y nunca se devuelve en consultas de portería. |
| **P4** | **Confidencialidad** | Cifrado en tránsito y control de acceso por mínimo privilegio | Toda comunicación cliente ↔ API Gateway ↔ `09-access-control-service` ↔ MySQL 8.0 viaja cifrada mediante **TLS 1.3** (`require_secure_transport = ON` en producción); los datos personales (`document_number`, `visitor_name`, `plate_number`) solo son accesibles por roles autorizados y enmascarados en reportes. |
| **P5** | **Disponibilidad** | Respaldos automáticos periódicos con RPO ≤ 1 hora | Copia lógica completa diaria mediante `mysqldump --single-transaction --routines --triggers` almacenada en almacenamiento externo cifrado, complementada con respaldo incremental de *binary logs* (`binlog`) cada hora para garantizar pérdida máxima de 1 hora ante falla del servidor. |
| **P6** | **Disponibilidad** | Pruebas periódicas de restauración verificadas | El primer domingo de cada mes se restaura el respaldo más reciente en un contenedor limpio de MySQL 8.0 de pruebas, verificando conteo de filas, integridad de vistas/triggers y tiempo de recuperación (RTO ≤ 30 minutos), dejando registro en el runbook. |

---

## 2. Matriz de roles y permisos (D5)

Se aplica **mínimo privilegio**: el usuario de la aplicación (`access_control_app`) es distinto del usuario de migraciones (`access_control_migrations`) y **no posee permisos DDL** (`CREATE`, `ALTER`, `DROP`). El rol de reportes/auditoría (`access_control_readonly`) solo consulta vistas sin acceso directo a columnas sensibles.

| Rol de BD | Propósito | `visits` | `visitor_vehicles` | `visitor_preauthorizations` | `access_zones` | `visit_access_zones` | `correspondence` | Permisos DDL |
|---|---|---|---|---|---|---|---|---|
| **`access_control_app`** | Cuenta usada por la API Spring Boot en operación diaria | `SELECT`, `INSERT`, `UPDATE` *(borrado lógico vía `deleted_at`)* | `SELECT`, `INSERT`, `UPDATE` *(borrado lógico)* | `SELECT`, `INSERT`, `UPDATE` *(borrado lógico)* | `SELECT` | `SELECT`, `INSERT`, `UPDATE`, `DELETE` | `SELECT`, `INSERT`, `UPDATE` *(borrado lógico)* | **Ninguno** |
| **`access_control_readonly`** | Consultas de auditoría, tablero de portería y reportes (`BOARD` / `ADMINISTRATOR`) | Sin acceso directo *(solo vía vista `v_active_visits`)* | Sin acceso directo *(solo vía vista `v_active_visits`)* | Sin acceso directo | `SELECT` | Sin acceso directo | Sin acceso directo *(solo vía vista de pendientes sin `pickup_pin_hash`)* | **Ninguno** |
| **`access_control_migrations`** | Cuenta exclusiva del pipeline CI/CD y Flyway para aplicar migraciones `V1`–`Vn` | `ALL` sobre el esquema `access_control_db` | `ALL` sobre el esquema `access_control_db` | `ALL` sobre el esquema `access_control_db` | `ALL` sobre el esquema `access_control_db` | `ALL` sobre el esquema `access_control_db` | `ALL` sobre el esquema `access_control_db` | `CREATE`, `ALTER`, `DROP`, `INDEX`, `TRIGGER` |

---

## 3. Tratamiento de datos personales · Ley 1581 de 2012 (D5)

Tratamiento de cada columna clasificada como dato personal en `access_control_db`, en cumplimiento de la normativa colombiana de protección de datos personales (Ley 1581 de 2012 y Decreto 1377 de 2013):

| Tabla.Columna | Clasificación | Finalidad informada | Autorización del titular | Plazo de conservación | Quién accede | Medida de protección |
|---|---|---|---|---|---|---|
| `visits.visitor_name` | Dato personal identificativo | Control de ingreso físico y seguridad del conjunto residencial (`FR12`) | Aviso de privacidad visible en portería y autorización verbal/escrita al ingresar | 12 meses desde la fecha de visita; luego anonimización | `SECURITY_GUARD` (operación), `ADMINISTRATOR` (auditoría) | TLS en tránsito, acceso por rol mínimo privilegio, borrado lógico |
| `visits.document_number` | Dato personal identificativo sensible al riesgo de suplantación | Verificación inequívoca de identidad del visitante al entrar y salir (`FR12`) | Aviso de privacidad en portería y consentimiento al presentar el documento | 12 meses desde la fecha de visita; luego anonimización | `SECURITY_GUARD` (registro), `ADMINISTRATOR` (solo investigación de incidentes) | TLS en tránsito, enmascarado parcial (`****5432`) en listados y vistas, cifrado en disco del volumen |
| `visitor_vehicles.plate_number` | Dato personal (identificador vehicular) | Control de acceso vehicular y seguridad de parqueaderos de visitantes (`FR13`) | Consentimiento informado al ingresar con vehículo a portería | 12 meses desde la fecha de visita | `SECURITY_GUARD`, `ADMINISTRATOR` | TLS en tránsito, acceso restringido por rol, sin exposición a otros residentes |
| `visitor_preauthorizations.visitor_name` | Dato personal identificativo | Agilizar el ingreso de invitados previamente autorizados por el residente (`FR22`) | Autorización previa declarada por el residente al registrar la preautorización en el portal | 90 días después de `valid_date` si `USED`/`EXPIRED` | Residente dueño (`:own`), `SECURITY_GUARD`, `ADMINISTRATOR` | Aislamiento `:own` por `unit_id`, TLS en tránsito, acceso por rol |
| `visitor_preauthorizations.visitor_doc_id` | Dato personal identificativo | Validar que la persona que llega a portería coincide con la preautorizada (`FR22`) | Autorización previa del residente bajo política de privacidad del conjunto | 90 días después de `valid_date` | Residente dueño (`:own`), `SECURITY_GUARD` | Enmascarado en listados, TLS en tránsito, mínimo privilegio |
| `visitor_preauthorizations.expected_plate` | Dato personal (identificador vehicular) | Validar ingreso vehicular preautorizado en portería (`FR22`) | Autorización previa del residente en el portal | 90 días después de `valid_date` | Residente dueño (`:own`), `SECURITY_GUARD` | TLS en tránsito, aislamiento por `unit_id` |
| `correspondence.recipient_name` | Dato personal identificativo | Identificar al destinatario de paquetes/sobres recibidos en portería (`FR15`, `FR16`) | Consentimiento del residente al vincularse al conjunto y usar el servicio de portería | 6 meses después de `delivered_at` | `SECURITY_GUARD`, residente de la unidad (`:own`), `ADMINISTRATOR` | TLS en tránsito, consulta restringida a la unidad destinataria, `pickup_pin_hash` protegido con BCrypt |
