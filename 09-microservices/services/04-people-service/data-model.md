# Data Model — `04-people-service` (`people_db`)

> **Responsable:** `@AlexandraVargass`  
> **Motor:** MySQL 8.0 (`ENGINE=InnoDB`, `utf8mb4_unicode_ci`) — Base de datos dedicada según `ADR-004`.  
> **Documentación integral G1 (M1, M2, D2, D3, normalización y seguridad del alcance conjunto `03-units-service` + `04-people-service`):**  
> - Modelo conceptual, lógico, verificación del estándar y motor: [`../03-units-service/data-model.md`](../03-units-service/data-model.md)  
> - Normalización `0FN → 3FN`: [`../03-units-service/normalization.md`](../03-units-service/normalization.md)  
> - Políticas de seguridad, roles y Ley 1581: [`../03-units-service/data-security.md`](../03-units-service/data-security.md)

---

## Diagrama lógico (`people_db`)

```mermaid
erDiagram
    persons ||--|{ person_phones : "fk_person_phones_persons"
    persons ||--o{ unit_occupancies : "fk_unit_occupancies_persons"

    persons {
        CHAR_36 id PK
        VARCHAR_100 first_name
        VARCHAR_100 last_name
        VARCHAR_20 document_type
        VARCHAR_50 document_number UK
        VARCHAR_255 email UK
        VARCHAR_20 person_type
        VARCHAR_20 status
        TIMESTAMP created_at
        TIMESTAMP updated_at
        CHAR_36 created_by
        CHAR_36 updated_by
        TIMESTAMP deleted_at
    }

    person_phones {
        CHAR_36 id PK
        CHAR_36 person_id FK
        VARCHAR_30 phone_number
        VARCHAR_20 phone_type
        BOOLEAN is_primary
        TIMESTAMP created_at
        TIMESTAMP updated_at
        CHAR_36 created_by
        CHAR_36 updated_by
        TIMESTAMP deleted_at
    }

    unit_occupancies {
        CHAR_36 id PK
        CHAR_36 person_id FK
        CHAR_36 unit_id "Ref externa -> 03-units-service (sin FK)"
        VARCHAR_20 occupancy_type
        VARCHAR_20 status
        DATE start_date
        DATE end_date
        TIMESTAMP created_at
        TIMESTAMP updated_at
        CHAR_36 created_by
        CHAR_36 updated_by
        TIMESTAMP deleted_at
    }

    outbox {
        CHAR_36 id PK
        CHAR_36 event_id UK
        CHAR_36 aggregate_id
        VARCHAR_50 aggregate_type
        VARCHAR_100 event_type
        JSON payload
        VARCHAR_150 routing_key
        VARCHAR_20 status
        INT retry_count
        DATETIME_3 processed_at
        TIMESTAMP created_at
        TIMESTAMP updated_at
        CHAR_36 created_by
        CHAR_36 updated_by
        TIMESTAMP deleted_at
    }
```

## Restricciones e invariantes clave

1. `uq_persons_document_number` y `uq_persons_email`: unicidad de documento y correo en `persons`.
2. `fk_person_phones_persons`: `FOREIGN KEY (person_id) REFERENCES persons(id) ON DELETE CASCADE ON UPDATE RESTRICT` (resuelve el atributo multivaluado de teléfonos en 1FN).
3. `fk_unit_occupancies_persons`: `FOREIGN KEY (person_id) REFERENCES persons(id) ON DELETE RESTRICT ON UPDATE RESTRICT`.
4. `unit_occupancies.unit_id` es referencia lógica hacia `03-units-service` **sin FK SQL** (`ADR-004`, `R9`).
5. `chk_unit_occupancies_dates`: `end_date IS NULL OR end_date >= start_date`.
6. Índices `idx_unit_occupancies_unit_status (unit_id, status)` e `idx_unit_occupancies_person_status (person_id, status)` para autorización `:own` (`BR-07`).
