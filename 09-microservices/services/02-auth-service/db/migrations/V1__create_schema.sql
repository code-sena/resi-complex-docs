-- V1__create_schema.sql
-- Servicio: 02-auth-service (iam-service) · Motor: MySQL 8.0 (InnoDB, utf8mb4_unicode_ci)
-- Crea el esquema dedicado iam_db y las 7 tablas normalizadas en 3FN del modelo de datos
-- con llave primaria nombrada, tipos, NOT NULL, auditoria completa y borrado logico.
-- Las llaves foraneas, CHECK, UNIQUE, indices, vistas, funcion y disparadores van en V2.

CREATE SCHEMA IF NOT EXISTS iam_db
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE iam_db;

-- Tabla 1: cuentas de autenticacion (FR01, FR20, BR-01, BR-02).
-- person_id pertenece a 04-people-service: referencia logica SIN llave foranea (ADR-004).
CREATE TABLE iam_db.users (
    id              CHAR(36)     NOT NULL,
    email           VARCHAR(255) NOT NULL,
    password_hash   VARCHAR(255) NOT NULL,
    person_id       CHAR(36)     NULL,
    status          VARCHAR(20)  NOT NULL DEFAULT 'PENDING_ACTIVATION',
    email_verified  BOOLEAN      NOT NULL DEFAULT FALSE,
    failed_attempts INT          NOT NULL DEFAULT 0,
    locked_until    TIMESTAMP    NULL,
    created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    created_by      CHAR(36)     NULL,
    updated_by      CHAR(36)     NULL,
    deleted_at      TIMESTAMP    NULL,
    CONSTRAINT pk_users PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Tabla 2: catalogo de los 5 roles canonicos RBAC (FR01, FR20).
CREATE TABLE iam_db.roles (
    id          CHAR(36)     NOT NULL,
    code        VARCHAR(30)  NOT NULL,
    name        VARCHAR(80)  NOT NULL,
    description VARCHAR(255) NOT NULL,
    is_system   BOOLEAN      NOT NULL DEFAULT TRUE,
    created_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    created_by  CHAR(36)     NULL,
    updated_by  CHAR(36)     NULL,
    deleted_at  TIMESTAMP    NULL,
    CONSTRAINT pk_roles PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Tabla 3: catalogo de permisos granulares RBAC recurso:accion (FR01, FR20, ADR-006).
CREATE TABLE iam_db.permissions (
    id          CHAR(36)     NOT NULL,
    code        VARCHAR(80)  NOT NULL,
    resource    VARCHAR(40)  NOT NULL,
    action      VARCHAR(30)  NOT NULL,
    description VARCHAR(255) NOT NULL,
    created_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    created_by  CHAR(36)     NULL,
    updated_by  CHAR(36)     NULL,
    deleted_at  TIMESTAMP    NULL,
    CONSTRAINT pk_permissions PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Tabla 4: tabla intermedia N:M entre users y roles (llave primaria compuesta).
CREATE TABLE iam_db.user_roles (
    user_id     CHAR(36)  NOT NULL,
    role_id     CHAR(36)  NOT NULL,
    assigned_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    created_at  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    created_by  CHAR(36)  NULL,
    updated_by  CHAR(36)  NULL,
    deleted_at  TIMESTAMP NULL,
    CONSTRAINT pk_user_roles PRIMARY KEY (user_id, role_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Tabla 5: tabla intermedia N:M entre roles y permissions (llave primaria compuesta).
CREATE TABLE iam_db.role_permissions (
    role_id       CHAR(36)  NOT NULL,
    permission_id CHAR(36)  NOT NULL,
    granted_at    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    created_at    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    created_by    CHAR(36)  NULL,
    updated_by    CHAR(36)  NULL,
    deleted_at    TIMESTAMP NULL,
    CONSTRAINT pk_role_permissions PRIMARY KEY (role_id, permission_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Tabla 6: sesiones rotativas de 7 dias con deteccion de reuso por familia (BR-03, ADR-006).
CREATE TABLE iam_db.refresh_tokens (
    id          CHAR(36)     NOT NULL,
    user_id     CHAR(36)     NOT NULL,
    token_hash  VARCHAR(255) NOT NULL,
    family_id   CHAR(36)     NOT NULL,
    revoked     BOOLEAN      NOT NULL DEFAULT FALSE,
    replaced_by CHAR(36)     NULL,
    client_ip   VARCHAR(45)  NULL,
    expires_at  TIMESTAMP    NOT NULL,
    created_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    created_by  CHAR(36)     NULL,
    updated_by  CHAR(36)     NULL,
    deleted_at  TIMESTAMP    NULL,
    CONSTRAINT pk_refresh_tokens PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Tabla 7: Transactional Outbox para eventos UserRegistered y UserActivated (ADR-005).
CREATE TABLE iam_db.outbox (
    id             CHAR(36)     NOT NULL,
    event_id       CHAR(36)     NOT NULL,
    event_type     VARCHAR(100) NOT NULL,
    aggregate_type VARCHAR(100) NOT NULL,
    aggregate_id   CHAR(36)     NOT NULL,
    payload        JSON         NOT NULL,
    routing_key    VARCHAR(150) NOT NULL,
    status         VARCHAR(20)  NOT NULL DEFAULT 'PENDING',
    retry_count    INT          NOT NULL DEFAULT 0,
    occurred_at    DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    created_at     TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at     TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    created_by     CHAR(36)     NULL,
    updated_by     CHAR(36)     NULL,
    deleted_at     TIMESTAMP    NULL,
    CONSTRAINT pk_outbox PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
