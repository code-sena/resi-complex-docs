-- ============================================================================
-- V1__create_schema.sql
-- Servicio: 03-units-service (alcance conjunto con 04-people-service)
-- Autora: @AlexandraVargass | Guia 2 (RAP 593107 - Artefacto D1)
-- Proposito: Crear el esquema units_db y las 6 tablas del modelo logico con
--            llave primaria nombrada, tipos exactos, NOT NULL y auditoria.
-- Nota: Las llaves foraneas, UNIQUE, CHECK, indices, vista, funcion y
--       disparadores se declaran en V2__constraints_indexes.sql.
-- Regla de inmutabilidad: una migracion aplicada NO se modifica; cambios nuevos
--                         se publican en V5__...
-- ============================================================================

CREATE SCHEMA IF NOT EXISTS units_db
    DEFAULT CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE units_db;

-- 1. Tabla units: inventario de espacios fisicos (FR02, FR03)
CREATE TABLE units_db.units (
    id          CHAR(36)    NOT NULL,
    unit_number VARCHAR(20) NOT NULL,
    block_tower VARCHAR(50) NULL,
    unit_type   VARCHAR(20) NOT NULL,
    status      VARCHAR(20) NOT NULL DEFAULT 'VACANT',
    created_at  TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at  TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    created_by  CHAR(36)    NOT NULL,
    updated_by  CHAR(36)    NOT NULL,
    deleted_at  TIMESTAMP   NULL,
    CONSTRAINT pk_units PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 2. Tabla commercial_establishments: perfil comercial 1:1 (FR04, BR-04)
CREATE TABLE units_db.commercial_establishments (
    id            CHAR(36)     NOT NULL,
    unit_id       CHAR(36)     NOT NULL,
    business_name VARCHAR(150) NOT NULL,
    business_type VARCHAR(100) NOT NULL,
    opening_time  TIME         NOT NULL,
    closing_time  TIME         NOT NULL,
    created_at    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    created_by    CHAR(36)     NOT NULL,
    updated_by    CHAR(36)     NOT NULL,
    deleted_at    TIMESTAMP    NULL,
    CONSTRAINT pk_commercial_establishments PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 3. Tabla persons: padron de residentes y comerciantes (FR21, BR-06, Ley 1581)
CREATE TABLE units_db.persons (
    id              CHAR(36)     NOT NULL,
    first_name      VARCHAR(100) NOT NULL,
    last_name       VARCHAR(100) NOT NULL,
    document_type   VARCHAR(20)  NOT NULL,
    document_number VARCHAR(50)  NOT NULL,
    email           VARCHAR(255) NOT NULL,
    person_type     VARCHAR(20)  NOT NULL,
    status          VARCHAR(20)  NOT NULL DEFAULT 'ACTIVE',
    created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    created_by      CHAR(36)     NOT NULL,
    updated_by      CHAR(36)     NOT NULL,
    deleted_at      TIMESTAMP    NULL,
    CONSTRAINT pk_persons PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 4. Tabla person_phones: telefonos de contacto normalizados en 1FN (HU-PPL-001)
CREATE TABLE units_db.person_phones (
    id           CHAR(36)    NOT NULL,
    person_id    CHAR(36)    NOT NULL,
    phone_number VARCHAR(30) NOT NULL,
    phone_type   VARCHAR(20) NOT NULL DEFAULT 'MOBILE',
    is_primary   BOOLEAN     NOT NULL DEFAULT FALSE,
    created_at   TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at   TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    created_by   CHAR(36)    NOT NULL,
    updated_by   CHAR(36)    NOT NULL,
    deleted_at   TIMESTAMP   NULL,
    CONSTRAINT pk_person_phones PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 5. Tabla unit_occupancies: historial de propiedad y arriendo (FR21, BR-07)
-- Nota ADR-004: unit_id es referencia logica entre bounded contexts (SIN FK SQL);
-- created_by y updated_by son referencias logicas a 02-auth-service (SIN FK SQL).
CREATE TABLE units_db.unit_occupancies (
    id             CHAR(36)    NOT NULL,
    person_id      CHAR(36)    NOT NULL,
    unit_id        CHAR(36)    NOT NULL,
    occupancy_type VARCHAR(20) NOT NULL,
    status         VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',
    start_date     DATE        NOT NULL,
    end_date       DATE        NULL,
    created_at     TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at     TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    created_by     CHAR(36)    NOT NULL,
    updated_by     CHAR(36)    NOT NULL,
    deleted_at     TIMESTAMP   NULL,
    CONSTRAINT pk_unit_occupancies PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 6. Tabla outbox: bandeja transaccional de eventos hacia RabbitMQ (ADR-005)
CREATE TABLE units_db.outbox (
    id             CHAR(36)     NOT NULL,
    event_id       CHAR(36)     NOT NULL,
    aggregate_id   CHAR(36)     NOT NULL,
    aggregate_type VARCHAR(50)  NOT NULL,
    event_type     VARCHAR(100) NOT NULL,
    payload        JSON         NOT NULL,
    routing_key    VARCHAR(150) NOT NULL,
    status         VARCHAR(20)  NOT NULL DEFAULT 'PENDING',
    retry_count    INT          NOT NULL DEFAULT 0,
    processed_at   DATETIME(3)  NULL,
    created_at     TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at     TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    created_by     CHAR(36)     NOT NULL,
    updated_by     CHAR(36)     NOT NULL,
    deleted_at     TIMESTAMP    NULL,
    CONSTRAINT pk_outbox PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
