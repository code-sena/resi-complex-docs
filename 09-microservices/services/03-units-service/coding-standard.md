# Estándar de codificación — `03-units-service` (alcance conjunto con `04-people-service`)

> **Responsable:** `@AlexandraVargass` · **Guía 2 (RAP 593106 — Artefacto C6)**  
> **Plataforma / Stack (C3):** Java 25 + Spring Boot 4.0.8 + MySQL 8.0 (`InnoDB`, `utf8mb4_unicode_ci`) + Flyway  
> Todas las reglas de base de datos de este documento están aplicadas en `db/migrations/V1__` a `V4__` y `db/tests/pruebas.sql`.

---

## 1. Reglas de nombrado (Código Java y Base de Datos MySQL 8.0)

| Categoría | Regla obligatoria | Ejemplo correcto | Ejemplo incorrecto |
|---|---|---|---|
| **Clases e interfaces (Java)** | `PascalCase`, sustantivo en singular y descriptivo de su responsabilidad (`Controller`, `Service`, `Repository`, `Request`, `Response`). | `UnitService`, `CommercialEstablishment`, `PersonResponse` | `unit_service`, `Units`, `ProcesarDatos` |
| **Métodos (Java)** | `camelCase`, iniciando con un verbo que exprese la acción (`register`, `find`, `deactivate`, `validate`). | `registerCommercialUnit()`, `findActiveByUnitId()` | `RegisterUnit()`, `registrar_unidad()`, `unit()` |
| **Atributos de clase (Java)** | `camelCase`, sustantivo descriptivo sin prefijos húngaros (`m_`, `str_`); booleanos con prefijo `is` o `has`. | `unitNumber`, `openingTime`, `isPrimary` | `strUnitNum`, `unit_number`, `flag1` |
| **Variables locales y parámetros (Java)** | `camelCase`, nombres claros evitando letras sueltas (salvo índices breves); inmutabilidad preferida (`final` / `record`). | `activeOccupancies`, `unitId`, `requestPayload` | `x`, `tempData`, `Unit_ID` |
| **Constantes (Java)** | `UPPER_SNAKE_CASE`, declaradas como `private static final` o `public static final` (incluyendo `enum`). | `DEFAULT_UNIT_STATUS`, `MAX_RETRY_COUNT`, `RESIDENTIAL` | `defaultUnitStatus`, `MaxRetryCount` |
| **Tablas (MySQL 8.0)** | `snake_case`, en **plural**, minúsculas, sin prefijos (`tbl_`) ni tildes (`R1`). | `units`, `commercial_establishments`, `person_phones` | `Unit`, `tbl_units`, `CommercialEstablishments` |
| **Campos / Columnas (MySQL 8.0)** | `snake_case`, minúsculas, sin abreviaturas crípticas; booleanos con prefijo `is_`; marcas UTC con sufijo `_at` (`R2`, `R5`). | `unit_number`, `business_name`, `is_primary`, `deleted_at` | `unitNum`, `nomCom`, `primaryFlag`, `fecBorrado` |
| **Llaves primarias y foráneas** | PK nombrada `pk_<tabla>`; columna FK como `<entidad_singular>_id` y restricción `fk_<tabla>_<tabla_referida>` con `ON DELETE` explícito (`R3`, `R4`). Prohibidas FKs entre servicios (`R9`). | `CONSTRAINT pk_units PRIMARY KEY (id)`, `CONSTRAINT fk_person_phones_persons FOREIGN KEY (person_id) REFERENCES persons(id) ON DELETE CASCADE` | `PRIMARY KEY (id)` sin nombre de restricción en script, o `FOREIGN KEY (unit_id) REFERENCES other_db.units(id)` |
| **Restricciones (`UNIQUE` y `CHECK`)** | Unicidades nombradas `uq_<tabla>_<columna(s)>` y validaciones de dominio nombradas `chk_<tabla>_<regla>` (`R8`). | `uq_units_unit_number`, `chk_units_unit_type`, `chk_unit_occupancies_dates` | `UNIQUE (unit_number)` anónimo, `units_chk_1` |
| **Índices, vistas y disparadores** | Índices `idx_<tabla>_<columna(s)>`, vistas `v_<descripcion>` y disparadores `trg_<tabla>_<evento>` (`R7`). | `idx_units_type_status`, `v_active_units_directory`, `trg_units_before_update` | `index1`, `vistaUnidades`, `trigger_upd` |

---

## 2. Reglas de formato, indentación y longitud de línea

| Aspecto | Regla obligatoria | Ejemplo correcto | Ejemplo incorrecto |
|---|---|---|---|
| **Indentación (Java y SQL)** | Exactamente **4 espacios** por nivel de bloque; **prohibidos los tabuladores (`\t`)** para evitar diferencias visuales en `git diff`. | `    id CHAR(36) NOT NULL,` (4 espacios) | `\tid CHAR(36) NOT NULL,` (tabulador mezclado) |
| **Longitud máxima de línea** | Máximo **120 caracteres** por línea en Java y SQL; partir cláusulas largas (`FOREIGN KEY`, `CHECK`, `SELECT`) en líneas indentadas. | `CONSTRAINT chk_units_status`<br/>`    CHECK (status IN ('OCCUPIED', 'VACANT', 'INACTIVE'))` | Una sola línea horizontal de 240 caracteres con 8 columnas y 4 restricciones seguidas |
| **Estilo SQL en migraciones** | Palabras reservadas SQL en **MAYÚSCULAS** (`CREATE TABLE`, `ALTER TABLE`, `NOT NULL`), identificadores en `snake_case` minúscula y una columna por línea. | `CREATE TABLE units_db.units (`<br/>`    id CHAR(36) NOT NULL,` | `create table Units(id char(36) not null, unit_number varchar(20));` |

---

## 3. Reglas de documentación del código y de los scripts SQL

### 3.1 Documentación en Java (Javadoc en clases y métodos públicos)
Toda clase de servicio/controlador y todo método público de negocio debe incluir bloque **Javadoc (`/** ... */`)** indicando qué hace, sus parámetros (`@param`), qué retorna (`@return`) y qué excepciones lanza (`@throws`):

**Correcto:**
```java
/**
 * Da de baja logica una unidad fisica previa verificacion de paz y salvo en facturacion (BR-05).
 *
 * @param unitId identificador UUID v4 de la unidad a inactivar
 * @param actorUserId identificador UUID del administrador autenticado (X-User-Id)
 * @return DTO con el estado actualizado de la unidad
 * @throws ResponseStatusException HTTP 404 si no existe o HTTP 409 si registra deuda pendiente
 */
public UnitResponse deactivateUnit(final String unitId, final String actorUserId) { ... }
```

**Incorrecto:**
```java
// borra unidad
public UnitResponse deactivateUnit(String id, String u) { ... }
```

### 3.2 Documentación en migraciones SQL (`V1__` a `V4__`)
Cada archivo de migración inicia con un encabezado que declara el archivo, servicio, propósito e inmutabilidad, y cada restricción `CHECK` o `UNIQUE` lleva un comentario citando la regla de negocio o requisito (`FR02`–`FR04`, `FR21`, `BR-04`–`BR-07`):

**Correcto:**
```sql
-- BR-04 / FR04: la hora de cierre de un establecimiento comercial debe ser posterior a la de apertura.
ALTER TABLE units_db.commercial_establishments
    ADD CONSTRAINT chk_commercial_establishments_hours CHECK (closing_time > opening_time);
```

**Incorrecto:**
```sql
ALTER TABLE commercial_establishments ADD CHECK (closing_time > opening_time);
```
