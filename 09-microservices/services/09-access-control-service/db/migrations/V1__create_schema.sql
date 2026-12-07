-- V1__create_schema.sql
-- Servicio: 09-access-control-service (resi-complex)
-- Responsable: @julianlp-hub
-- Crea el esquema access_control_db y las 6 tablas propias del modelo de datos (G1)
-- con llaves primarias nombradas, tipos MySQL 8.0, NOT NULL, auditoria y borrado logico.
-- Las FK, CHECK, UNIQUE, indices, vista y triggers se definen en V2.

CREATE DATABASE IF NOT EXISTS access_control_db
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE access_control_db;

CREATE TABLE access_zones (
    id              CHAR(36)    NOT NULL,
    zone_code       VARCHAR(20) NOT NULL,
    name            VARCHAR(80) NOT NULL,
    zone_type       VARCHAR(20) NOT NULL,
    requires_escort BOOLEAN     NOT NULL DEFAULT FALSE,
    created_at      TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    created_by      CHAR(36)    NOT NULL,
    updated_by      CHAR(36)    NULL,
    deleted_at      TIMESTAMP   NULL,
    CONSTRAINT pk_access_zones PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- unit_id pertenece a 03-units-service y authorized_by a 04-people-service (sin FK, ADR-004).
CREATE TABLE visitor_preauthorizations (
    id              CHAR(36)     NOT NULL,
    unit_id         CHAR(36)     NOT NULL,
    authorized_by   CHAR(36)     NOT NULL,
    visitor_name    VARCHAR(150) NOT NULL,
    visitor_doc_id  VARCHAR(30)  NULL,
    expected_plate  VARCHAR(15)  NULL,
    valid_date      DATE         NOT NULL,
    status          VARCHAR(20)  NOT NULL DEFAULT 'PENDING',
    created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    created_by      CHAR(36)     NOT NULL,
    updated_by      CHAR(36)     NULL,
    deleted_at      TIMESTAMP    NULL,
    CONSTRAINT pk_visitor_preauthorizations PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- unit_id pertenece a 03-units-service y logged_by a 02-auth-service (sin FK, ADR-004).
CREATE TABLE visits (
    id                  CHAR(36)     NOT NULL,
    unit_id             CHAR(36)     NOT NULL,
    preauthorization_id CHAR(36)     NULL,
    logged_by           CHAR(36)     NOT NULL,
    visitor_name        VARCHAR(150) NOT NULL,
    document_number     VARCHAR(30)  NOT NULL,
    visitor_type        VARCHAR(20)  NOT NULL,
    entry_at            TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    exit_at             TIMESTAMP    NULL,
    status              VARCHAR(20)  NOT NULL DEFAULT 'ACTIVE',
    created_at          TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at          TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    created_by          CHAR(36)     NOT NULL,
    updated_by          CHAR(36)     NULL,
    deleted_at          TIMESTAMP    NULL,
    CONSTRAINT pk_visits PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE visitor_vehicles (
    id           CHAR(36)    NOT NULL,
    visit_id     CHAR(36)    NOT NULL,
    plate_number VARCHAR(15) NOT NULL,
    vehicle_type VARCHAR(20) NOT NULL,
    color        VARCHAR(30) NULL,
    created_at   TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at   TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    created_by   CHAR(36)    NOT NULL,
    updated_by   CHAR(36)    NULL,
    deleted_at   TIMESTAMP   NULL,
    CONSTRAINT pk_visitor_vehicles PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Tabla intermedia N:M entre visits y access_zones con llave primaria compuesta.
CREATE TABLE visit_access_zones (
    visit_id   CHAR(36)     NOT NULL,
    zone_id    CHAR(36)     NOT NULL,
    granted_at TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    notes      VARCHAR(200) NULL,
    created_at TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    created_by CHAR(36)     NOT NULL,
    updated_by CHAR(36)     NULL,
    deleted_at TIMESTAMP    NULL,
    CONSTRAINT pk_visit_access_zones PRIMARY KEY (visit_id, zone_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- unit_id (03-units), logged_by (02-auth) y delivered_to (04-people) sin FK (ADR-004).
CREATE TABLE correspondence (
    id              CHAR(36)     NOT NULL,
    unit_id         CHAR(36)     NOT NULL,
    logged_by       CHAR(36)     NOT NULL,
    delivered_to    CHAR(36)     NULL,
    recipient_name  VARCHAR(150) NOT NULL,
    package_type    VARCHAR(30)  NOT NULL,
    courier_name    VARCHAR(80)  NULL,
    description     VARCHAR(200) NULL,
    pickup_pin_hash VARCHAR(100) NOT NULL,
    status          VARCHAR(20)  NOT NULL DEFAULT 'PENDING_PICKUP',
    received_at     TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    delivered_at    TIMESTAMP    NULL,
    created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    created_by      CHAR(36)     NOT NULL,
    updated_by      CHAR(36)     NULL,
    deleted_at      TIMESTAMP    NULL,
    CONSTRAINT pk_correspondence PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
