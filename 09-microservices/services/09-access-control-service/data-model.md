# Data Model — Access Control Service (`access_control_db`)

> Dedicated database schema for `resi-complex-access-control-service`.  
> Engine: **MySQL 8.0+** | Charset: `utf8mb4` | Collation: `utf8mb4_unicode_ci`  
> Schema evolution managed strictly via **Flyway** migrations (`V1__init_access.sql`).

---

## 1. Entity-Relationship Diagram

```mermaid
erDiagram
    VISITS {
        VARCHAR(36) id PK "UUID identifier"
        VARCHAR(150) visitor_name "Full name"
        VARCHAR(50) document_number "Identity card / passport"
        VARCHAR(36) destination_unit_id "Target unit UUID"
        VARCHAR(30) visit_type "PERSONAL_VISITOR, COMMERCIAL_CLIENT"
        VARCHAR(20) vehicle_plate "License plate"
        VARCHAR(20) vehicle_type "CAR, MOTORCYCLE, NONE"
        TIMESTAMP entry_time "Admission timestamp"
        TIMESTAMP exit_time "Departure timestamp (NULL while active)"
        VARCHAR(36) guard_user_id "Security guard UUID"
        VARCHAR(20) status "ACTIVE, COMPLETED"
        TIMESTAMP created_at "Audit timestamp"
        TIMESTAMP updated_at "Update timestamp"
        TIMESTAMP deleted_at "Soft delete timestamp"
    }

    CORRESPONDENCE {
        VARCHAR(36) id PK "UUID identifier"
        VARCHAR(36) unit_id "Target unit UUID"
        VARCHAR(150) recipient_name "Recipient person name"
        VARCHAR(50) package_type "ENVELOPE, BOX, FOOD_DELIVERY"
        VARCHAR(100) tracking_or_courier "Carrier / courier name"
        VARCHAR(20) status "PENDING_PICKUP, DELIVERED"
        TIMESTAMP received_at "Front desk reception timestamp"
        TIMESTAMP delivered_at "Occupant handover timestamp"
        TIMESTAMP created_at "Audit timestamp"
        TIMESTAMP updated_at "Update timestamp"
        TIMESTAMP deleted_at "Soft delete timestamp"
    }
```

---

## 2. Table Specifications

### Table: `visits`

**Purpose:** Logs all individual admissions to the complex, tying the visitor to their destination unit and optional vehicle.

```sql
CREATE TABLE visits (
    id                  VARCHAR(36)  PRIMARY KEY,
    visitor_name        VARCHAR(150) NOT NULL,
    document_number     VARCHAR(50)  NOT NULL,
    destination_unit_id VARCHAR(36)  NOT NULL,
    visit_type          VARCHAR(30)  NOT NULL, -- 'PERSONAL_VISITOR' or 'COMMERCIAL_CLIENT'
    vehicle_plate       VARCHAR(20)  NULL,
    vehicle_type        VARCHAR(20)  NULL,     -- 'CAR', 'MOTORCYCLE', 'NONE'
    entry_time          TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    exit_time           TIMESTAMP    NULL,
    guard_user_id       VARCHAR(36)  NULL,
    status              VARCHAR(20)  NOT NULL DEFAULT 'ACTIVE', -- 'ACTIVE', 'COMPLETED'
    created_at          TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at          TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    deleted_at          TIMESTAMP    NULL
);

CREATE INDEX idx_visits_status ON visits (status);
CREATE INDEX idx_visits_unit ON visits (destination_unit_id);
CREATE INDEX idx_visits_plate ON visits (vehicle_plate);
```

### Table: `correspondence`

**Purpose:** Tracks mail, envelopes, parcels, and deliveries received at the guard booth until handed over to the resident.

```sql
CREATE TABLE correspondence (
    id                  VARCHAR(36)  PRIMARY KEY,
    unit_id             VARCHAR(36)  NOT NULL,
    recipient_name      VARCHAR(150) NOT NULL,
    package_type        VARCHAR(50)  NOT NULL, -- 'ENVELOPE', 'BOX', 'FOOD_DELIVERY'
    tracking_or_courier VARCHAR(100) NULL,     -- e.g. Servientrega, Envia, Rappi
    status              VARCHAR(20)  NOT NULL DEFAULT 'PENDING_PICKUP', -- 'PENDING_PICKUP', 'DELIVERED'
    received_at         TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    delivered_at        TIMESTAMP    NULL,
    created_at          TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at          TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    deleted_at          TIMESTAMP    NULL
);

CREATE INDEX idx_corr_status ON correspondence (status);
CREATE INDEX idx_corr_unit ON correspondence (unit_id);
```

---

## 3. Data Dictionary

| Table | Column | Type | Nullable | Description |
|-------|--------|------|:--------:|-------------|
| `visits` | `visit_type` | `VARCHAR(30)` | No | Distinguishes personal visitors (`PERSONAL_VISITOR`) from shoppers/diners (`COMMERCIAL_CLIENT`). |
| `visits` | `status` | `VARCHAR(20)` | No | `ACTIVE` while inside the complex; `COMPLETED` once exit is timestamped. |
| `visits` | `exit_time` | `TIMESTAMP` | Yes | Recorded when the guard clicks "Registrar Salida". |
| `correspondence` | `package_type` | `VARCHAR(50)` | No | Category of package (`ENVELOPE`, `BOX`, `FOOD_DELIVERY`). |
| `correspondence` | `status` | `VARCHAR(20)` | No | `PENDING_PICKUP` until resident claims it, then `DELIVERED`. |

---

## 4. Modeling Decisions

1. **State Machine Integrity:** A visit cannot be marked `COMPLETED` without setting `exit_time`. A package cannot transition to `DELIVERED` without setting `delivered_at`.
2. **Compound Indexing for Fast Portería Search:** Indexing `status` and `destination_unit_id` ensures instantaneous UI responses when guards search by apartment or plate on touch screens.
3. **Database per Service:** No foreign key constraints tie `visits` or `correspondence` to `units_db` directly; integration is logical by UUID.

---

## Schema migration

- **Herramienta:** scripts SQL versionados ejecutados automáticamente por el contenedor MySQL 8.0 (`/docker-entrypoint-initdb.d`) al inicializar un volumen limpio, 100 % compatibles con **Flyway** (`SPRING_FLYWAY_ENABLED=true`).
- **Ubicación:** `09-microservices/services/09-access-control-service/db/migrations/`
- **Convención de nombres:** `V<n>__<descripcion_en_snake_case>.sql`:
  - `V1__create_schema.sql`: esquema `access_control_db` y las 6 tablas propias con PK y auditoría.
  - `V2__constraints_indexes.sql`: FK internas, `UNIQUE`, `CHECK`, índices, vistas (`v_active_visits`, `v_pending_correspondence`) y trigger `trg_visits_before_update`.
  - `V3__security_roles.sql`: roles de mínimo privilegio (`access_control_app`, `access_control_readonly`) con `GRANT` y `REVOKE`.
  - `V4__seed.sql`: datos de prueba ficticios (≥ 5 filas por tabla principal y filas en `visit_access_zones`).
- **Regla de inmutabilidad:** una migración ya aplicada en un ambiente compartido **nunca se edita**; cualquier ajuste posterior se crea como una nueva migración incremental (`V5__...sql`).
- **Estrategia de reversión:** en entorno local, `docker compose down -v` seguido de `docker compose up -d` reconstruye el esquema limpio desde cero; en ambientes con datos, se genera una migración compensatoria nueva previa copia de seguridad con `mysqldump --single-transaction` y verificación de restauración.
