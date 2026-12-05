# Evidencia de Normalización (`0FN → 3FN`) — `09-access-control-service`

> **Microservicio:** `09-access-control-service` (`access_control_db`)  
> **Responsable:** `@julianlp-hub`  
> **Guía:** G1 · RAP 593101 (Artefacto M3)

Este documento demuestra la normalización paso a paso de **dos tablas propias** del microservicio `09-access-control-service` desde su forma no normalizada (`0FN`) hasta Tercera Forma Normal (`3FN`), escribiendo explícitamente las dependencias funcionales y verificando que el resultado coincida exactamente con el modelo lógico en [data-model.md](./data-model.md).

---

## Caso 1: Control de accesos por zona de una visita (incluye llave compuesta y dependencia parcial)

### Estado inicial (`0FN`)

En la planilla manual inicial de portería se registraba en una sola tabla cada visita junto con las zonas autorizadas y los documentos/teléfonos del visitante:

`accesos_zona_plano(visit_id, zone_id, visitor_name, document_number, unit_id, visitor_type, entry_at, zone_code, zone_name, zone_type, requires_escort, access_channels, granted_at, notes)`

- **Llave primaria compuesta:** `(visit_id, zone_id)`
- **Problema de atomicidad:** `access_channels` guardaba múltiples valores en la misma celda (ejemplo: `"PEATONAL, VEHICULAR"` o múltiples zonas en una lista separada por comas).

### Dependencias funcionales identificadas

1. `visit_id → visitor_name, document_number, unit_id, visitor_type, entry_at` *(dependencia parcial: depende solo de `visit_id`, no de `zone_id`)*
2. `zone_id → zone_code, zone_name, zone_type, requires_escort` *(dependencia parcial: depende solo de `zone_id`, no de `visit_id`)*
3. `zone_code → zone_name, zone_type, requires_escort` *(clave candidata de `access_zones`)*
4. `(visit_id, zone_id) → granted_at, notes` *(dependencia funcional completa de toda la llave compuesta)*

### Proceso paso a paso (`0FN → 1FN → 2FN → 3FN`)

| Forma Normal | Violación detectada | Acción aplicada | Estado resultante |
|---|---|---|---|
| **1FN** | Valores no atómicos en `access_channels` y listas de zonas en una sola celda | Se garantiza un único valor atómico por celda (una fila por combinación `(visit_id, zone_id)` y se clasifica el tipo de acceso en atributos atómicos) | `accesos_zona_1fn(visit_id, zone_id, visitor_name, document_number, unit_id, visitor_type, entry_at, zone_code, zone_name, zone_type, requires_escort, granted_at, notes)` con PK `(visit_id, zone_id)` |
| **2FN** | **Dependencias parciales** sobre la llave compuesta `(visit_id, zone_id)`: los datos del visitante dependen únicamente de `visit_id`, y los datos de la zona dependen únicamente de `zone_id` | Se separa la información propia de la visita en `visits`, la propia de la zona en `access_zones`, y en `visit_access_zones` quedan solo los atributos que dependen de la llave compuesta completa | • `visits(id, unit_id, visitor_name, document_number, visitor_type, entry_at, ...)`<br>• `access_zones(id, zone_code, name, zone_type, requires_escort, ...)`<br>• `visit_access_zones(visit_id, zone_id, granted_at, notes, ...)` con PK `(visit_id, zone_id)` |
| **3FN** | Se verifica que en `visits`, `access_zones` y `visit_access_zones` no existan atributos no clave que dependan de otro atributo no clave | `zone_code` es clave candidata (`UNIQUE`) de `access_zones`, no un atributo no clave arbitrario; ningún otro atributo presenta dependencia transitiva | Las tres tablas quedan en **3FN**, coincidiendo con [data-model.md](./data-model.md) |

---

## Caso 2: Registro plano de visitas, preautorización y vehículo (incluye dependencia transitiva)

### Estado inicial (`0FN`)

En el primer borrador de `data-model.md` (antes de normalizar), una sola tabla `visitas_plano` concentraba los datos del ingreso, la preautorización del residente y los datos del vehículo:

`visitas_plano(id, unit_id, logged_by, visitor_name, document_number, visitor_type, entry_at, exit_at, status, preauthorization_id, preauth_authorized_by, preauth_valid_date, preauth_status, vehicle_info)`

- **Llave primaria simple:** `id` (identificador de la visita)
- **Problema de atomicidad:** `vehicle_info` agrupaba varios datos en una sola columna de texto (ejemplo: `"ABC-123 | CAR | GRIS"`).

### Dependencias funcionales identificadas

1. `id → unit_id, logged_by, visitor_name, document_number, visitor_type, entry_at, exit_at, status, preauthorization_id`
2. `id → preauthorization_id → preauth_authorized_by, preauth_valid_date, preauth_status` *(**dependencia transitiva**: los datos de la preautorización dependen del atributo no clave `preauthorization_id`, no directamente de la visita)*
3. `id → vehicle_id → plate_number, vehicle_type, color` *(entidad opcional 1:1 que genera nulos masivos en visitas peatonales y dependencia sobre el vehículo)*

### Proceso paso a paso (`0FN → 1FN → 2FN → 3FN`)

| Forma Normal | Violación detectada | Acción aplicada | Estado resultante |
|---|---|---|---|
| **1FN** | Columna compuesta `vehicle_info` con múltiples datos concatenados (`placa`, `tipo`, `color`) | Se descomponen en columnas atómicas (`plate_number`, `vehicle_type`, `color`) | `visitas_1fn(id, unit_id, logged_by, visitor_name, document_number, visitor_type, entry_at, exit_at, status, preauthorization_id, preauth_authorized_by, preauth_valid_date, preauth_status, plate_number, vehicle_type, color)` |
| **2FN** | La tabla tiene llave primaria simple (`id`), por lo que no existen dependencias parciales | Se confirma cumplimiento de 2FN y se preparan las dependencias transitivas para 3FN | Misma relación `visitas_1fn`, ya en 2FN |
| **3FN** | **Dependencia transitiva** `id → preauthorization_id → preauth_authorized_by, preauth_valid_date, preauth_status`; además los atributos del vehículo pertenecen a una entidad propia opcional (`visitor_vehicles`) | Se extraen los atributos de la preautorización a `visitor_preauthorizations` (dejando solo `preauthorization_id` como FK nullable en `visits`) y los atributos vehiculares a `visitor_vehicles` (con `visit_id` FK `UNIQUE` para relación 1:1 opcional) | • `visitor_preauthorizations(id, unit_id, authorized_by, visitor_name, visitor_doc_id, expected_plate, valid_date, status, ...)`<br>• `visits(id, unit_id, preauthorization_id, logged_by, visitor_name, document_number, visitor_type, entry_at, exit_at, status, ...)`<br>• `visitor_vehicles(id, visit_id, plate_number, vehicle_type, color, ...)` |

---

## Verificación final de coherencia y desnormalización documentada

1. **Coherencia con el modelo lógico:** Las 6 tablas resultantes (`visits`, `visitor_vehicles`, `visitor_preauthorizations`, `access_zones`, `visit_access_zones`, `correspondence`) coinciden al 100 % con las especificaciones y el diagrama `erDiagram` de [data-model.md](./data-model.md).
2. **Instantánea histórica documentada (no es violación de 3FN):** `visits.visitor_name` y `visits.document_number` se conservan en `visits` aunque exista `visitor_preauthorizations.visitor_name`, porque representan la **foto verificada en portería al momento del ingreso** (puede diferir o existir sin preautorización). Del mismo modo, `correspondence.recipient_name` almacena el nombre rotulado físicamente en el paquete al momento de su recepción.
