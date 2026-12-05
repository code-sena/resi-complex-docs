# Estándar de Codificación — `09-access-control-service`

> **Microservicio:** `09-access-control-service` (`resi-complex-access-control-service`)  
> **Stack:** Java 25 (17+ baseline) + Spring Boot 4.0.8 + MySQL 8.0 (`InnoDB`)  
> **Responsable:** `@julianlp-hub`  
> **Guía:** G2 · RAP 593106 (Artefacto C6)

Este estándar aplica al código fuente Java/Spring Boot del microservicio y a todos los scripts SQL de `db/migrations/` y `db/tests/`, en coherencia con `06-data/modeling-conventions.md`.

---

## 1. Reglas de nombrado — Código Java / Spring Boot

| Elemento | Regla | Ejemplo correcto | Ejemplo incorrecto |
|---|---|---|---|
| **Clases e interfaces** | `PascalCase`, sustantivo en singular, sin abreviaturas opacas | `VisitRegistrationService`, `CorrespondenceRepository` | `visit_service`, `CorrRepo`, `Visits` |
| **Métodos y funciones** | `camelCase`, verbo en infinitivo/acción claro | `registerVisitorEntry()`, `verifyPickupPin()` | `RegisterVisitor()`, `pin_check()`, `data()` |
| **Atributos de clase** | `camelCase`, nombre descriptivo; booleanos con prefijo `is`/`has`/`requires` | `destinationUnitId`, `requiresEscort` | `dest_uid`, `escortFlag`, `UnitId` |
| **Variables locales y parámetros** | `camelCase`, descriptivas (evitar nombres de una sola letra fuera de índices simples) | `activeVisit`, `pickupPinHash` | `v`, `x1`, `Pickup_Pin` |
| **Constantes (`static final`)** | `UPPER_SNAKE_CASE` | `MAX_PLATE_LENGTH`, `DEFAULT_VISIT_STATUS` | `maxPlateLength`, `default_status` |
| **Paquetes Java** | Todo en minúsculas, sin guiones bajos ni mayúsculas | `com.resicomplex.accesscontrol.domain.model` | `com.ResiComplex.Access_Control.Domain` |

---

## 2. Reglas de nombrado — Base de datos (MySQL 8.0)

| Elemento | Regla | Ejemplo correcto | Ejemplo incorrecto |
|---|---|---|---|
| **Tablas** | `snake_case`, minúsculas, en plural (o sustantivo colectivo), sin prefijos `tbl_` | `visits`, `visitor_vehicles`, `visit_access_zones` | `tbl_visit`, `VisitorVehicle`, `Visit` |
| **Columnas / campos** | `snake_case`, minúsculas, descriptivas; fechas UTC con sufijo `_at` o `_date` | `plate_number`, `entry_at`, `deleted_at` | `plateNum`, `FechaIngreso`, `del` |
| **Llaves foráneas (FK)** | Columna `<entidad_singular>_id`; restricción `fk_<tabla>_<referenciada>` con `ON DELETE` explícito. **Nunca hacia otro microservicio.** | `CONSTRAINT fk_visitor_vehicles_visits FOREIGN KEY (visit_id) REFERENCES visits(id) ON DELETE CASCADE` | `idVisit`, FK anónima o FK hacia `units_db.units` |
| **Llave primaria (PK)** | Entidades propias: `id CHAR(36) NOT NULL`, `CONSTRAINT pk_<tabla> PRIMARY KEY (id)`. Tablas N:M: PK compuesta | `CONSTRAINT pk_visits PRIMARY KEY (id)`, `CONSTRAINT pk_visit_access_zones PRIMARY KEY (visit_id, zone_id)` | `id INT AUTO_INCREMENT` mezclado con UUID |
| **Restricciones `UNIQUE` y `CHECK`** | Prefijo `uq_<tabla>_<columna(s)>` y `chk_<tabla>_<regla>` con nombre explícito | `CONSTRAINT uq_access_zones_zone_code UNIQUE (zone_code)`, `CONSTRAINT chk_visits_status CHECK (...)` | `UNIQUE (zone_code)` sin nombre |
| **Índices** | Prefijo `idx_<tabla>_<columna(s)>` | `CREATE INDEX idx_visits_status_entry_at ON visits (status, entry_at);` | `CREATE INDEX index1 ON visits (status);` |
| **Vistas, funciones y triggers** | Prefijos `v_`, `fn_` y `trg_<tabla>_<evento>` en `snake_case` | `v_active_visits`, `trg_visits_before_update` | `VistaActivas`, `trigger1` |

---

## 3. Formato, indentación y longitud de línea

| Aspecto | Regla | Ejemplo correcto | Ejemplo incorrecto |
|---|---|---|---|
| **Indentación** | **4 espacios** por nivel, **sin tabuladores** (`\t`) en Java y SQL | Cuatro espacios consistentes en bloques y columnas de `CREATE TABLE` | Mezcla de tabuladores y 2 espacios |
| **Longitud de línea** | Máximo **100 caracteres** por línea (dividir firmas largas y cláusulas SQL) | Cláusulas `SELECT`, `FROM`, `JOIN`, `WHERE` en líneas separadas | Una consulta SQL de 220 caracteres en una sola línea |
| **Estilo SQL** | Palabras clave SQL en `MAYÚSCULAS`, identificadores en `minúsculas`, una columna por línea en `CREATE TABLE` | `CREATE TABLE access_control_db.visits (`<br>`    id CHAR(36) NOT NULL,` | `create table Visits(id char(36),visitor_name varchar(150))` |
| **Cierre de archivos** | Codificación `UTF-8` sin BOM, fin de línea `LF` y salto de línea final | Archivo terminado en nueva línea | Archivo en `Windows-1252` con caracteres corruptos |

---

## 4. Documentación del código y scripts SQL

| Contexto | Regla | Ejemplo correcto | Ejemplo incorrecto |
|---|---|---|---|
| **Clases y métodos públicos (Java)** | **Javadoc** obligatorio describiendo propósito, `@param`, `@return` y `@throws` | `/** Registra el ingreso de un visitante. @param command datos del ingreso @return visita creada @throws UnitNotFoundException si la unidad no existe */` | Sin Javadoc o comentario trivial `// metodo registrar` |
| **Scripts de migración SQL** | Encabezado al inicio indicando versión, servicio y objetivo + comentario con la regla de negocio (`FR`/`BR`) en cada `CHECK` y `UNIQUE` | `-- V2__constraints_indexes.sql`<br>`-- BR-13: clasificacion obligatoria del visitante` | Script SQL sin encabezado ni explicación de reglas |
| **Secretos y configuración** | Nunca escribir contraseñas reales en Java, YAML ni SQL; usar variables de entorno | `password: ${DB_PASSWORD}` | `password: "Admin1234!"` hardcodeada en el archivo |
