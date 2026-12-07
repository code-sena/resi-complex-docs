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

## Servicio: 09-access-control-service (@julianlp-hub)

| Tabla | Columna | Tipo | Tamaño | Nulo | Restricciones | Dominio / valores | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|
| `visits` | `id` | `CHAR` | 36 | No | `PK (pk_visits)` | UUID v4 | Identificador único de la visita | No |
| `visits` | `unit_id` | `CHAR` | 36 | No | Ref. externa sin FK (`03-units-service`), `INDEX` | UUID v4 válido en `units_db` | Unidad destino del visitante | No |
| `visits` | `preauthorization_id` | `CHAR` | 36 | Sí | `FK → visitor_preauthorizations(id) ON DELETE SET NULL`, `INDEX` | UUID v4 o `NULL` | Preautorización que originó la visita | No |
| `visits` | `logged_by` | `CHAR` | 36 | No | Ref. externa sin FK (`02-auth-service`) | UUID v4 de usuario `SECURITY_GUARD` | Guardia que registró el ingreso | No |
| `visits` | `visitor_name` | `VARCHAR` | 150 | No | `NOT NULL` | Texto alfabético 2–150 caracteres | Nombre completo del visitante | **Sí** |
| `visits` | `document_number` | `VARCHAR` | 30 | No | `NOT NULL` | Alfanumérico 5–30 caracteres (CC, CE, pasaporte) | Número de documento de identidad del visitante | **Sí** |
| `visits` | `visitor_type` | `VARCHAR` | 20 | No | `CHECK (chk_visits_visitor_type)` | `PERSONAL`, `COMMERCIAL_CLIENT` | Clasificación del visitante (`BR-13`) | No |
| `visits` | `entry_at` | `TIMESTAMP` | — | No | `DEFAULT CURRENT_TIMESTAMP`, `INDEX` | Fecha/hora UTC | Instante de ingreso al conjunto | No |
| `visits` | `exit_at` | `TIMESTAMP` | — | Sí | `CHECK (exit_at IS NULL OR exit_at >= entry_at)` | Fecha/hora UTC ≥ `entry_at` o `NULL` | Instante de salida del conjunto | No |
| `visits` | `status` | `VARCHAR` | 20 | No | `DEFAULT 'ACTIVE'`, `CHECK (chk_visits_status)`, `INDEX` | `ACTIVE`, `COMPLETED` | Estado actual de la visita | No |
| `visits` | `created_at` | `TIMESTAMP` | — | No | `DEFAULT CURRENT_TIMESTAMP` | Fecha/hora UTC | Marca de auditoría de creación | No |
| `visits` | `updated_at` | `TIMESTAMP` | — | No | `DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` | Fecha/hora UTC | Marca de auditoría de última modificación | No |
| `visits` | `created_by` | `CHAR` | 36 | No | Ref. externa sin FK (`02-auth-service`) | UUID v4 | Usuario que creó el registro | No |
| `visits` | `updated_by` | `CHAR` | 36 | Sí | Ref. externa sin FK (`02-auth-service`) | UUID v4 o `NULL` | Usuario que modificó el registro | No |
| `visits` | `deleted_at` | `TIMESTAMP` | — | Sí | — | Fecha/hora UTC o `NULL` (activo) | Marca de borrado lógico | No |
| `visitor_vehicles` | `id` | `CHAR` | 36 | No | `PK (pk_visitor_vehicles)` | UUID v4 | Identificador único del registro vehicular | No |
| `visitor_vehicles` | `visit_id` | `CHAR` | 36 | No | `UNIQUE (uq_visitor_vehicles_visit_id)`, `FK → visits(id) ON DELETE CASCADE` | UUID v4 existente en `visits` | Visita asociada al vehículo (relación 1:1 opcional) | No |
| `visitor_vehicles` | `plate_number` | `VARCHAR` | 15 | No | `CHECK (CHAR_LENGTH(plate_number) >= 5)`, `INDEX` | Placa alfanumérica en mayúsculas (ej. `ABC123`) | Placa del vehículo visitante | **Sí** |
| `visitor_vehicles` | `vehicle_type` | `VARCHAR` | 20 | No | `CHECK (chk_visitor_vehicles_type)` | `CAR`, `MOTORCYCLE`, `BICYCLE`, `TRUCK`, `OTHER` | Clasificación del vehículo | No |
| `visitor_vehicles` | `color` | `VARCHAR` | 30 | Sí | — | Texto libre hasta 30 caracteres | Color visible del vehículo | No |
| `visitor_vehicles` | `created_at` | `TIMESTAMP` | — | No | `DEFAULT CURRENT_TIMESTAMP` | Fecha/hora UTC | Marca de auditoría de creación | No |
| `visitor_vehicles` | `updated_at` | `TIMESTAMP` | — | No | `DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` | Fecha/hora UTC | Marca de auditoría de actualización | No |
| `visitor_vehicles` | `created_by` | `CHAR` | 36 | No | Ref. externa sin FK (`02-auth-service`) | UUID v4 | Usuario creador | No |
| `visitor_vehicles` | `updated_by` | `CHAR` | 36 | Sí | Ref. externa sin FK (`02-auth-service`) | UUID v4 o `NULL` | Usuario modificador | No |
| `visitor_vehicles` | `deleted_at` | `TIMESTAMP` | — | Sí | — | Fecha/hora UTC o `NULL` (activo) | Marca de borrado lógico | No |
| `visitor_preauthorizations` | `id` | `CHAR` | 36 | No | `PK (pk_visitor_preauthorizations)` | UUID v4 | Identificador único de la preautorización | No |
| `visitor_preauthorizations` | `unit_id` | `CHAR` | 36 | No | Ref. externa sin FK (`03-units-service`), `INDEX` | UUID v4 válido en `units_db` | Unidad que emite la preautorización | No |
| `visitor_preauthorizations` | `authorized_by` | `CHAR` | 36 | No | Ref. externa sin FK (`04-people-service`) | UUID v4 de residente con ocupación activa | Persona que autoriza la visita | No |
| `visitor_preauthorizations` | `visitor_name` | `VARCHAR` | 150 | No | `NOT NULL` | Texto alfabético 2–150 caracteres | Nombre del visitante esperado | **Sí** |
| `visitor_preauthorizations` | `visitor_doc_id` | `VARCHAR` | 30 | Sí | — | Alfanumérico 5–30 caracteres o `NULL` | Documento esperado del visitante | **Sí** |
| `visitor_preauthorizations` | `expected_plate` | `VARCHAR` | 15 | Sí | — | Placa alfanumérica o `NULL` | Placa esperada del vehículo | **Sí** |
| `visitor_preauthorizations` | `valid_date` | `DATE` | — | No | `INDEX` | Fecha `YYYY-MM-DD` | Día de vigencia de la preautorización | No |
| `visitor_preauthorizations` | `status` | `VARCHAR` | 20 | No | `DEFAULT 'PENDING'`, `CHECK (chk_preauth_status)`, `INDEX` | `PENDING`, `USED`, `EXPIRED`, `CANCELLED` | Estado del ciclo de vida de la preautorización | No |
| `visitor_preauthorizations` | `created_at` | `TIMESTAMP` | — | No | `DEFAULT CURRENT_TIMESTAMP` | Fecha/hora UTC | Marca de auditoría de creación | No |
| `visitor_preauthorizations` | `updated_at` | `TIMESTAMP` | — | No | `DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` | Fecha/hora UTC | Marca de auditoría de actualización | No |
| `visitor_preauthorizations` | `created_by` | `CHAR` | 36 | No | Ref. externa sin FK (`02-auth-service`) | UUID v4 | Usuario creador | No |
| `visitor_preauthorizations` | `updated_by` | `CHAR` | 36 | Sí | Ref. externa sin FK (`02-auth-service`) | UUID v4 o `NULL` | Usuario modificador | No |
| `visitor_preauthorizations` | `deleted_at` | `TIMESTAMP` | — | Sí | — | Fecha/hora UTC o `NULL` (activo) | Marca de borrado lógico | No |
| `access_zones` | `id` | `CHAR` | 36 | No | `PK (pk_access_zones)` | UUID v4 | Identificador único de la zona física | No |
| `access_zones` | `zone_code` | `VARCHAR` | 20 | No | `UNIQUE (uq_access_zones_zone_code)` | Código corto en mayúsculas (ej. `TORRE-A`) | Código único operativo de la zona | No |
| `access_zones` | `name` | `VARCHAR` | 80 | No | `NOT NULL` | Texto descriptivo 3–80 caracteres | Nombre legible de la zona del conjunto | No |
| `access_zones` | `zone_type` | `VARCHAR` | 20 | No | `CHECK (chk_access_zones_type)` | `RESIDENTIAL`, `COMMERCIAL`, `COMMON_AREA`, `PARKING` | Categoría de la zona | No |
| `access_zones` | `requires_escort` | `BOOLEAN` | — | No | `DEFAULT FALSE` | `TRUE` / `FALSE` | Indica si requiere acompañamiento o confirmación previa | No |
| `access_zones` | `created_at` | `TIMESTAMP` | — | No | `DEFAULT CURRENT_TIMESTAMP` | Fecha/hora UTC | Marca de auditoría de creación | No |
| `access_zones` | `updated_at` | `TIMESTAMP` | — | No | `DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` | Fecha/hora UTC | Marca de auditoría de actualización | No |
| `access_zones` | `created_by` | `CHAR` | 36 | No | Ref. externa sin FK (`02-auth-service`) | UUID v4 | Usuario creador | No |
| `access_zones` | `updated_by` | `CHAR` | 36 | Sí | Ref. externa sin FK (`02-auth-service`) | UUID v4 o `NULL` | Usuario modificador | No |
| `access_zones` | `deleted_at` | `TIMESTAMP` | — | Sí | — | Fecha/hora UTC o `NULL` (activo) | Marca de borrado lógico | No |
| `visit_access_zones` | `visit_id` | `CHAR` | 36 | No | `PK compuesta`, `FK → visits(id) ON DELETE CASCADE` | UUID v4 existente en `visits` | Visita a la que se autoriza acceso | No |
| `visit_access_zones` | `zone_id` | `CHAR` | 36 | No | `PK compuesta`, `FK → access_zones(id) ON DELETE RESTRICT`, `INDEX` | UUID v4 existente en `access_zones` | Zona autorizada para la visita | No |
| `visit_access_zones` | `granted_at` | `TIMESTAMP` | — | No | `DEFAULT CURRENT_TIMESTAMP` | Fecha/hora UTC | Instante en que se autorizó el paso | No |
| `visit_access_zones` | `notes` | `VARCHAR` | 200 | Sí | — | Texto libre hasta 200 caracteres | Observaciones de portería sobre el acceso | No |
| `visit_access_zones` | `created_at` | `TIMESTAMP` | — | No | `DEFAULT CURRENT_TIMESTAMP` | Fecha/hora UTC | Marca de auditoría de creación | No |
| `visit_access_zones` | `updated_at` | `TIMESTAMP` | — | No | `DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` | Fecha/hora UTC | Marca de auditoría de actualización | No |
| `visit_access_zones` | `created_by` | `CHAR` | 36 | No | Ref. externa sin FK (`02-auth-service`) | UUID v4 | Usuario creador | No |
| `visit_access_zones` | `updated_by` | `CHAR` | 36 | Sí | Ref. externa sin FK (`02-auth-service`) | UUID v4 o `NULL` | Usuario modificador | No |
| `visit_access_zones` | `deleted_at` | `TIMESTAMP` | — | Sí | — | Fecha/hora UTC o `NULL` (activo) | Marca de borrado lógico | No |
| `correspondence` | `id` | `CHAR` | 36 | No | `PK (pk_correspondence)` | UUID v4 | Identificador único del paquete o sobre | No |
| `correspondence` | `unit_id` | `CHAR` | 36 | No | Ref. externa sin FK (`03-units-service`), `INDEX` | UUID v4 válido en `units_db` | Unidad destinataria de la correspondencia | No |
| `correspondence` | `logged_by` | `CHAR` | 36 | No | Ref. externa sin FK (`02-auth-service`) | UUID v4 de usuario `SECURITY_GUARD` | Guardia que recibió el paquete | No |
| `correspondence` | `delivered_to` | `CHAR` | 36 | Sí | Ref. externa sin FK (`04-people-service`) | UUID v4 de residente o `NULL` | Persona que reclamó el paquete | No |
| `correspondence` | `recipient_name` | `VARCHAR` | 150 | No | `NOT NULL` | Texto alfabético 2–150 caracteres | Nombre rotulado del destinatario | **Sí** |
| `correspondence` | `package_type` | `VARCHAR` | 30 | No | `CHECK (chk_correspondence_package_type)` | `ENVELOPE`, `BOX`, `FOOD_DELIVERY`, `OTHER` | Tipo físico de correspondencia | No |
| `correspondence` | `courier_name` | `VARCHAR` | 80 | Sí | — | Texto libre (ej. Servientrega, Coordinadora) | Empresa mensajera o domiciliario | No |
| `correspondence` | `description` | `VARCHAR` | 200 | Sí | — | Texto libre hasta 200 caracteres | Descripción física breve del envío | No |
| `correspondence` | `pickup_pin_hash` | `VARCHAR` | 100 | No | `NOT NULL` | Hash BCrypt con sal (`$2a$10$...`) | Hash del PIN de 4 dígitos para entrega segura (`BR-14`) | No |
| `correspondence` | `status` | `VARCHAR` | 20 | No | `DEFAULT 'PENDING_PICKUP'`, `CHECK (chk_correspondence_status)`, `INDEX` | `PENDING_PICKUP`, `DELIVERED` | Estado actual del paquete | No |
| `correspondence` | `received_at` | `TIMESTAMP` | — | No | `DEFAULT CURRENT_TIMESTAMP` | Fecha/hora UTC | Instante de recepción en portería | No |
| `correspondence` | `delivered_at` | `TIMESTAMP` | — | Sí | `CHECK (delivered_at IS NULL OR delivered_at >= received_at)` | Fecha/hora UTC ≥ `received_at` o `NULL` | Instante de entrega verificada | No |
| `correspondence` | `created_at` | `TIMESTAMP` | — | No | `DEFAULT CURRENT_TIMESTAMP` | Fecha/hora UTC | Marca de auditoría de creación | No |
| `correspondence` | `updated_at` | `TIMESTAMP` | — | No | `DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` | Fecha/hora UTC | Marca de auditoría de actualización | No |
| `correspondence` | `created_by` | `CHAR` | 36 | No | Ref. externa sin FK (`02-auth-service`) | UUID v4 | Usuario creador | No |
| `correspondence` | `updated_by` | `CHAR` | 36 | Sí | Ref. externa sin FK (`02-auth-service`) | UUID v4 o `NULL` | Usuario modificador | No |
| `correspondence` | `deleted_at` | `TIMESTAMP` | — | Sí | — | Fecha/hora UTC o `NULL` (activo) | Marca de borrado lógico | No |
