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

## Servicio: 03-units-service y 04-people-service (@AlexandraVargass)

> Coincide al 100 % con el modelo lógico de [`09-microservices/services/03-units-service/data-model.md`](../09-microservices/services/03-units-service/data-model.md) (6 tablas, 71 columnas · Motor MySQL 8.0).

| Tabla | Columna | Tipo | Tamaño | Nulo | Restricciones | Dominio / valores | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|
| `units` | `id` | CHAR | 36 | No | PK | UUID v4 | Identificador único de la unidad física | No |
| `units` | `unit_number` | VARCHAR | 20 | No | UNIQUE (`uq_units_unit_number`) | Texto alfanumérico único (ej. `Apto 301`, `Local 5`) | Nomenclatura visible de la unidad en el conjunto | No |
| `units` | `block_tower` | VARCHAR | 50 | Sí | — | Texto libre controlado (ej. `Torre A`, `Zona Comercial`) | Torre, bloque o sector físico donde se ubica la unidad | No |
| `units` | `unit_type` | VARCHAR | 20 | No | CHECK (`chk_units_unit_type`) | `RESIDENTIAL` \| `COMMERCIAL` | Clasificador de negocio para tarifas y anuncios | No |
| `units` | `status` | VARCHAR | 20 | No | DEFAULT `'VACANT'`, CHECK (`chk_units_status`) | `OCCUPIED` \| `VACANT` \| `INACTIVE` | Estado operativo actual de la unidad | No |
| `units` | `created_at` | TIMESTAMP | — | No | DEFAULT `CURRENT_TIMESTAMP` | Fecha/hora UTC | Marca temporal de creación del registro | No |
| `units` | `updated_at` | TIMESTAMP | — | No | DEFAULT `CURRENT_TIMESTAMP ON UPDATE` | Fecha/hora UTC | Marca temporal de última actualización | No |
| `units` | `created_by` | CHAR | 36 | No | Ref externa `02-auth-service` (sin FK) | UUID v4 de usuario IAM | Usuario que creó el registro (`X-User-Id`) | No |
| `units` | `updated_by` | CHAR | 36 | No | Ref externa `02-auth-service` (sin FK) | UUID v4 de usuario IAM | Último usuario que modificó el registro | No |
| `units` | `deleted_at` | TIMESTAMP | — | Sí | — | `NULL` (activa) o fecha/hora UTC | Marca temporal de borrado lógico (`BR-05`) | No |
| `commercial_establishments` | `id` | CHAR | 36 | No | PK | UUID v4 | Identificador único del establecimiento comercial | No |
| `commercial_establishments` | `unit_id` | CHAR | 36 | No | UNIQUE (`uq_commercial_establishments_unit_id`), FK `units(id)` `ON DELETE RESTRICT` | UUID v4 existente en `units` con `unit_type='COMMERCIAL'` | Referencia 1:1 estricta a la unidad comercial (`FR04`, `BR-04`) | No |
| `commercial_establishments` | `business_name` | VARCHAR | 150 | No | — | Texto no vacío (1–150 caracteres) | Razón social o nombre comercial del local | No |
| `commercial_establishments` | `business_type` | VARCHAR | 100 | No | — | Categoría económica (ej. Panadería, Farmacia) | Actividad comercial desarrollada en el local | No |
| `commercial_establishments` | `opening_time` | TIME | — | No | — | `00:00:00` a `23:59:59` | Hora de inicio de atención al público | No |
| `commercial_establishments` | `closing_time` | TIME | — | No | CHECK (`chk_commercial_establishments_hours`: `closing_time > opening_time`) | `00:00:01` a `23:59:59` mayor a `opening_time` | Hora de cierre de atención al público | No |
| `commercial_establishments` | `created_at` | TIMESTAMP | — | No | DEFAULT `CURRENT_TIMESTAMP` | Fecha/hora UTC | Marca temporal de creación | No |
| `commercial_establishments` | `updated_at` | TIMESTAMP | — | No | DEFAULT `CURRENT_TIMESTAMP ON UPDATE` | Fecha/hora UTC | Marca temporal de última actualización | No |
| `commercial_establishments` | `created_by` | CHAR | 36 | No | Ref externa `02-auth-service` (sin FK) | UUID v4 de usuario IAM | Usuario que creó el perfil comercial | No |
| `commercial_establishments` | `updated_by` | CHAR | 36 | No | Ref externa `02-auth-service` (sin FK) | UUID v4 de usuario IAM | Último usuario que modificó el perfil comercial | No |
| `commercial_establishments` | `deleted_at` | TIMESTAMP | — | Sí | — | `NULL` (activo) o fecha/hora UTC | Marca temporal de borrado lógico | No |
| `persons` | `id` | CHAR | 36 | No | PK | UUID v4 | Identificador único de la persona en el padrón | No |
| `persons` | `first_name` | VARCHAR | 100 | No | — | Texto no vacío (1–100 caracteres) | Nombres del residente o comerciante | **Sí** |
| `persons` | `last_name` | VARCHAR | 100 | No | — | Texto no vacío (1–100 caracteres) | Apellidos del residente o comerciante | **Sí** |
| `persons` | `document_type` | VARCHAR | 20 | No | CHECK (`chk_persons_document_type`) | `CC` \| `CE` \| `NIT` \| `PASSPORT` | Tipo de documento legal de identificación | **Sí** |
| `persons` | `document_number` | VARCHAR | 50 | No | UNIQUE (`uq_persons_document_number`) | 5–50 caracteres alfanuméricos sin espacios | Número de documento de identidad único | **Sí** |
| `persons` | `email` | VARCHAR | 255 | No | UNIQUE (`uq_persons_email`) | Formato RFC 5322 en minúsculas | Correo electrónico de contacto del titular | **Sí** |
| `persons` | `person_type` | VARCHAR | 20 | No | CHECK (`chk_persons_person_type`) | `RESIDENT` \| `COMMERCIAL_OWNER` \| `COMMERCIAL_TENANT` | Perfil de negocio en el conjunto (`BR-06`) | No |
| `persons` | `status` | VARCHAR | 20 | No | DEFAULT `'ACTIVE'`, CHECK (`chk_persons_status`) | `ACTIVE` \| `INACTIVE` | Estado administrativo del perfil | No |
| `persons` | `created_at` | TIMESTAMP | — | No | DEFAULT `CURRENT_TIMESTAMP` | Fecha/hora UTC | Marca temporal de creación | No |
| `persons` | `updated_at` | TIMESTAMP | — | No | DEFAULT `CURRENT_TIMESTAMP ON UPDATE` | Fecha/hora UTC | Marca temporal de última actualización | No |
| `persons` | `created_by` | CHAR | 36 | No | Ref externa `02-auth-service` (sin FK) | UUID v4 de usuario IAM | Usuario que creó el perfil | No |
| `persons` | `updated_by` | CHAR | 36 | No | Ref externa `02-auth-service` (sin FK) | UUID v4 de usuario IAM | Último usuario que modificó el perfil | No |
| `persons` | `deleted_at` | TIMESTAMP | — | Sí | — | `NULL` (activa) o fecha/hora UTC | Marca temporal de borrado lógico | No |
| `person_phones` | `id` | CHAR | 36 | No | PK | UUID v4 | Identificador único del teléfono registrado | No |
| `person_phones` | `person_id` | CHAR | 36 | No | FK `persons(id)` `ON DELETE CASCADE` | UUID v4 existente en `persons` | Persona titular del teléfono (resuelve atributo multivaluado en 1FN) | No |
| `person_phones` | `phone_number` | VARCHAR | 30 | No | UNIQUE (`uq_person_phones_person_number`: `(person_id, phone_number)`) | Formato telefónico E.164 / local (7–30 caracteres) | Número telefónico de contacto del titular | **Sí** |
| `person_phones` | `phone_type` | VARCHAR | 20 | No | DEFAULT `'MOBILE'`, CHECK (`chk_person_phones_type`) | `MOBILE` \| `LANDLINE` \| `WHATSAPP` | Tipo de línea telefónica | No |
| `person_phones` | `is_primary` | BOOLEAN | — | No | DEFAULT `FALSE` | `TRUE` \| `FALSE` | Indica si es el teléfono principal de contacto | No |
| `person_phones` | `created_at` | TIMESTAMP | — | No | DEFAULT `CURRENT_TIMESTAMP` | Fecha/hora UTC | Marca temporal de creación | No |
| `person_phones` | `updated_at` | TIMESTAMP | — | No | DEFAULT `CURRENT_TIMESTAMP ON UPDATE` | Fecha/hora UTC | Marca temporal de última actualización | No |
| `person_phones` | `created_by` | CHAR | 36 | No | Ref externa `02-auth-service` (sin FK) | UUID v4 de usuario IAM | Usuario que registró el teléfono | No |
| `person_phones` | `updated_by` | CHAR | 36 | No | Ref externa `02-auth-service` (sin FK) | UUID v4 de usuario IAM | Último usuario que modificó el teléfono | No |
| `person_phones` | `deleted_at` | TIMESTAMP | — | Sí | — | `NULL` (activo) o fecha/hora UTC | Marca temporal de borrado lógico | No |
| `unit_occupancies` | `id` | CHAR | 36 | No | PK | UUID v4 | Identificador único del vínculo de ocupación | No |
| `unit_occupancies` | `person_id` | CHAR | 36 | No | FK `persons(id)` `ON DELETE RESTRICT` | UUID v4 existente en `persons` | Persona propietaria o arrendataria de la unidad | No |
| `unit_occupancies` | `unit_id` | CHAR | 36 | No | Ref externa `03-units-service` (sin FK), UNIQUE `(person_id, unit_id, start_date)` | UUID v4 validado vía REST `03-units-service` | Identificador lógico de la unidad ocupada (`ADR-004`) | No |
| `unit_occupancies` | `occupancy_type` | VARCHAR | 20 | No | CHECK (`chk_unit_occupancies_type`) | `OWNER` \| `TENANT` | Calidad jurídica de la ocupación (`FR21`) | No |
| `unit_occupancies` | `status` | VARCHAR | 20 | No | DEFAULT `'ACTIVE'`, CHECK (`chk_unit_occupancies_status`) | `ACTIVE` \| `INACTIVE` | Vigencia de la ocupación para autorización `:own` (`BR-07`) | No |
| `unit_occupancies` | `start_date` | DATE | — | No | UNIQUE `(person_id, unit_id, start_date)` | Fecha calendario `YYYY-MM-DD` | Fecha de inicio de la ocupación o contrato | No |
| `unit_occupancies` | `end_date` | DATE | — | Sí | CHECK (`chk_unit_occupancies_dates`: `end_date IS NULL OR end_date >= start_date`) | `NULL` (vigente) o fecha ≥ `start_date` | Fecha de terminación de la ocupación (`HU-PPL-002`) | No |
| `unit_occupancies` | `created_at` | TIMESTAMP | — | No | DEFAULT `CURRENT_TIMESTAMP` | Fecha/hora UTC | Marca temporal de creación | No |
| `unit_occupancies` | `updated_at` | TIMESTAMP | — | No | DEFAULT `CURRENT_TIMESTAMP ON UPDATE` | Fecha/hora UTC | Marca temporal de última actualización | No |
| `unit_occupancies` | `created_by` | CHAR | 36 | No | Ref externa `02-auth-service` (sin FK) | UUID v4 de usuario IAM | Usuario que registró la ocupación | No |
| `unit_occupancies` | `updated_by` | CHAR | 36 | No | Ref externa `02-auth-service` (sin FK) | UUID v4 de usuario IAM | Último usuario que actualizó la ocupación | No |
| `unit_occupancies` | `deleted_at` | TIMESTAMP | — | Sí | — | `NULL` (activa) o fecha/hora UTC | Marca temporal de borrado lógico | No |
| `outbox` | `id` | CHAR | 36 | No | PK | UUID v4 | Identificador único del registro en la bandeja de salida | No |
| `outbox` | `event_id` | CHAR | 36 | No | UNIQUE (`uq_outbox_event_id`) | UUID v4 | Clave de idempotencia del evento de dominio | No |
| `outbox` | `aggregate_id` | CHAR | 36 | No | — | UUID v4 | Identificador de la entidad raíz emisora del evento | No |
| `outbox` | `aggregate_type` | VARCHAR | 50 | No | — | `Unit` \| `CommercialEstablishment` \| `Person` \| `UnitOccupancy` | Nombre del agregado de dominio emisor | No |
| `outbox` | `event_type` | VARCHAR | 100 | No | — | Nombre canónico de evento (ej. `UnitRegistered`, `PersonRegistered`) | Tipo de evento publicado al broker | No |
| `outbox` | `payload` | JSON | — | No | — | Documento JSON válido | Carga útil serializada del evento (sin secretos) | No |
| `outbox` | `routing_key` | VARCHAR | 150 | No | — | Clave AMQP (ej. `units.unit.registered`) | Ruta en el exchange `resicomplex.events` | No |
| `outbox` | `status` | VARCHAR | 20 | No | DEFAULT `'PENDING'`, CHECK (`chk_outbox_status`) | `PENDING` \| `PUBLISHED` \| `FAILED` | Estado de entrega hacia RabbitMQ | No |
| `outbox` | `retry_count` | INT | — | No | DEFAULT `0`, CHECK (`chk_outbox_retry_count`: `retry_count >= 0`) | Entero ≥ 0 | Número de intentos realizados por el publicador | No |
| `outbox` | `processed_at` | DATETIME | 3 | Sí | — | `NULL` o fecha/hora UTC con milisegundos | Instante en que el evento fue publicado exitosamente | No |
| `outbox` | `created_at` | TIMESTAMP | — | No | DEFAULT `CURRENT_TIMESTAMP` | Fecha/hora UTC | Marca temporal de creación del evento | No |
| `outbox` | `updated_at` | TIMESTAMP | — | No | DEFAULT `CURRENT_TIMESTAMP ON UPDATE` | Fecha/hora UTC | Marca temporal de última actualización | No |
| `outbox` | `created_by` | CHAR | 36 | No | Ref externa `02-auth-service` (sin FK) | UUID v4 de usuario IAM o proceso | Usuario/proceso que originó el evento | No |
| `outbox` | `updated_by` | CHAR | 36 | No | Ref externa `02-auth-service` (sin FK) | UUID v4 de usuario IAM o worker | Worker que actualizó el estado del evento | No |
| `outbox` | `deleted_at` | TIMESTAMP | — | Sí | — | `NULL` (activo) o fecha/hora UTC | Marca de archivado lógico tras retención | No |
