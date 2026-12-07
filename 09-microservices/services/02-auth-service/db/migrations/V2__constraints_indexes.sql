-- V2__constraints_indexes.sql
-- Servicio: 02-auth-service (iam-service) · Motor: MySQL 8.0
-- Agrega 6 FKs internas nombradas con ON DELETE, 6 UNIQUE, 10 CHECK, 8 indices,
-- 2 vistas de negocio/seguridad, 1 funcion y 2 disparadores BEFORE INSERT/UPDATE.

USE iam_db;

-- ============================================================================
-- 1. LLAVES FORANEAS INTERNAS (cero FKs hacia otros microservicios - ADR-004)
-- ============================================================================

-- Al eliminar fisicamente en mantenimiento una cuenta, se limpian sus asignaciones.
ALTER TABLE iam_db.user_roles
    ADD CONSTRAINT fk_user_roles_users
        FOREIGN KEY (user_id) REFERENCES iam_db.users (id)
        ON DELETE CASCADE ON UPDATE RESTRICT,
    -- No se permite borrar un rol mientras tenga usuarios asignados.
    ADD CONSTRAINT fk_user_roles_roles
        FOREIGN KEY (role_id) REFERENCES iam_db.roles (id)
        ON DELETE RESTRICT ON UPDATE RESTRICT;

-- Al eliminar un rol, se remueven sus vinculos; no se elimina un permiso en uso.
ALTER TABLE iam_db.role_permissions
    ADD CONSTRAINT fk_role_permissions_roles
        FOREIGN KEY (role_id) REFERENCES iam_db.roles (id)
        ON DELETE CASCADE ON UPDATE RESTRICT,
    ADD CONSTRAINT fk_role_permissions_permissions
        FOREIGN KEY (permission_id) REFERENCES iam_db.permissions (id)
        ON DELETE RESTRICT ON UPDATE RESTRICT;

-- Sesiones dependen del ciclo de vida del usuario; rotacion previa tolera nulidad.
ALTER TABLE iam_db.refresh_tokens
    ADD CONSTRAINT fk_refresh_tokens_users
        FOREIGN KEY (user_id) REFERENCES iam_db.users (id)
        ON DELETE CASCADE ON UPDATE RESTRICT,
    ADD CONSTRAINT fk_refresh_tokens_replaced_by
        FOREIGN KEY (replaced_by) REFERENCES iam_db.refresh_tokens (id)
        ON DELETE SET NULL ON UPDATE RESTRICT;

-- ============================================================================
-- 2. RESTRICCIONES UNIQUE (reglas de unicidad del dominio)
-- ============================================================================

ALTER TABLE iam_db.users
    -- FR01: cada correo identifica de forma unica una sola cuenta.
    ADD CONSTRAINT uq_users_email UNIQUE (email),
    -- FR01/FR20: una persona de 04-people-service tiene a lo sumo una cuenta.
    ADD CONSTRAINT uq_users_person_id UNIQUE (person_id);

ALTER TABLE iam_db.roles
    -- FR20: codigo de rol unico en el catalogo RBAC.
    ADD CONSTRAINT uq_roles_code UNIQUE (code);

ALTER TABLE iam_db.permissions
    -- ADR-006: codigo de permiso unico para claims JWT.
    ADD CONSTRAINT uq_permissions_code UNIQUE (code);

ALTER TABLE iam_db.refresh_tokens
    -- BR-03: cada hash de refresh token rotativo es irrepetible.
    ADD CONSTRAINT uq_refresh_tokens_token_hash UNIQUE (token_hash);

ALTER TABLE iam_db.outbox
    -- ADR-005: garantia de idempotencia global por event_id.
    ADD CONSTRAINT uq_outbox_event_id UNIQUE (event_id);

-- ============================================================================
-- 3. RESTRICCIONES CHECK (reglas de negocio en el motor)
-- ============================================================================

ALTER TABLE iam_db.users
    -- FR01: estructura minima de correo electronico valido.
    ADD CONSTRAINT chk_users_email_format CHECK (email LIKE '%@%.%'),
    -- Politica D4 (P-04): BCrypt con sal exige al menos 60 caracteres; bloquea texto plano corto.
    ADD CONSTRAINT chk_users_password_hash_len CHECK (CHAR_LENGTH(password_hash) >= 60),
    -- FR01/FR20/BR-02: estados permitidos del ciclo de vida de la cuenta.
    ADD CONSTRAINT chk_users_status CHECK (
        status IN ('PENDING_ACTIVATION', 'ACTIVE', 'INACTIVE', 'LOCKED')
    ),
    -- BR-02: contador de intentos fallidos acotado entre 0 y 10.
    ADD CONSTRAINT chk_users_failed_attempts CHECK (failed_attempts BETWEEN 0 AND 10);

ALTER TABLE iam_db.roles
    -- 00-governance/security-policy.md: exactamente los 5 roles canonicos de resi-complex.
    ADD CONSTRAINT chk_roles_code CHECK (
        code IN ('ADMINISTRATOR', 'BOARD', 'PERSON', 'MAINTENANCE_STAFF', 'SECURITY_GUARD')
    );

ALTER TABLE iam_db.permissions
    -- Catalogo acotado de acciones RBAC autorizadas.
    ADD CONSTRAINT chk_permissions_action CHECK (
        action IN ('create', 'read', 'update', 'delete', 'manage', 'approve', 'export')
    );

ALTER TABLE iam_db.refresh_tokens
    -- BR-03/P-04: el token opaco siempre se persiste como hash criptografico (>= 60 chars).
    ADD CONSTRAINT chk_refresh_tokens_hash_len CHECK (CHAR_LENGTH(token_hash) >= 60),
    -- BR-03: la expiracion del token debe ser estrictamente posterior a su emision.
    ADD CONSTRAINT chk_refresh_tokens_expires CHECK (expires_at > created_at);

ALTER TABLE iam_db.outbox
    -- ADR-005: estados validos del despachador outbox.
    ADD CONSTRAINT chk_outbox_status CHECK (status IN ('PENDING', 'PUBLISHED', 'FAILED')),
    -- ADR-005: limite de reintentos antes de pasar a dead-letter.
    ADD CONSTRAINT chk_outbox_retry_count CHECK (retry_count BETWEEN 0 AND 10);

-- ============================================================================
-- 4. INDICES JUSTIFICADOS (FKs internas y consultas frecuentes)
-- ============================================================================

CREATE INDEX idx_users_status_deleted ON iam_db.users (status, deleted_at);
CREATE INDEX idx_users_person_id ON iam_db.users (person_id);
CREATE INDEX idx_user_roles_role_id ON iam_db.user_roles (role_id);
CREATE INDEX idx_role_permissions_permission_id ON iam_db.role_permissions (permission_id);
CREATE INDEX idx_refresh_tokens_user_id ON iam_db.refresh_tokens (user_id);
CREATE INDEX idx_refresh_tokens_family_revoked ON iam_db.refresh_tokens (family_id, revoked);
CREATE INDEX idx_refresh_tokens_expires_at ON iam_db.refresh_tokens (expires_at);
CREATE INDEX idx_outbox_status_occurred ON iam_db.outbox (status, occurred_at);

-- ============================================================================
-- 5. VISTAS DE NEGOCIO Y SEGURIDAD
-- ============================================================================

-- Vista 1 (P-06 / D5): directorio de usuarios activos con correo enmascarado y sin password_hash.
CREATE SQL SECURITY DEFINER VIEW iam_db.v_active_user_roles AS
SELECT
    u.id AS user_id,
    CONCAT(LEFT(u.email, 2), '***@', SUBSTRING_INDEX(u.email, '@', -1)) AS email_masked,
    u.status,
    u.email_verified,
    u.failed_attempts,
    r.code AS role_code,
    r.name AS role_name,
    ur.assigned_at
FROM iam_db.users u
JOIN iam_db.user_roles ur
    ON ur.user_id = u.id AND ur.deleted_at IS NULL
JOIN iam_db.roles r
    ON r.id = ur.role_id AND r.deleted_at IS NULL
WHERE u.deleted_at IS NULL;

-- Vista 2 (FR20): matriz efectiva de permisos por rol para GET /api/v1/roles.
CREATE SQL SECURITY DEFINER VIEW iam_db.v_role_permission_matrix AS
SELECT
    r.code AS role_code,
    r.name AS role_name,
    p.code AS permission_code,
    p.resource,
    p.action
FROM iam_db.roles r
JOIN iam_db.role_permissions rp
    ON rp.role_id = r.id AND rp.deleted_at IS NULL
JOIN iam_db.permissions p
    ON p.id = rp.permission_id AND p.deleted_at IS NULL
WHERE r.deleted_at IS NULL;

-- ============================================================================
-- 6. FUNCION Y DISPARADORES DE INTEGRIDAD DE NEGOCIO
-- ============================================================================

DELIMITER $$

-- Funcion (BR-03): cuenta los refresh tokens vigentes (no revocados ni vencidos) de un usuario.
CREATE FUNCTION iam_db.fn_count_active_sessions(p_user_id CHAR(36))
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_total INT DEFAULT 0;
    SELECT COUNT(*)
    INTO v_total
    FROM iam_db.refresh_tokens rt
    WHERE rt.user_id = p_user_id
      AND rt.revoked = FALSE
      AND rt.deleted_at IS NULL
      AND rt.expires_at > UTC_TIMESTAMP();
    RETURN v_total;
END$$

-- Disparador 1 (FR01): normaliza el correo electronico a minusculas y sin espacios al insertar.
CREATE TRIGGER iam_db.trg_users_email_lower_before_insert
BEFORE INSERT ON iam_db.users
FOR EACH ROW
BEGIN
    SET NEW.email = LOWER(TRIM(NEW.email));
END$$

-- Disparador 2 (BR-02): al alcanzar 5 intentos fallidos en cuenta ACTIVE, bloquea 15 minutos.
CREATE TRIGGER iam_db.trg_users_auto_lock_before_update
BEFORE UPDATE ON iam_db.users
FOR EACH ROW
BEGIN
    SET NEW.email = LOWER(TRIM(NEW.email));
    IF NEW.failed_attempts >= 5 AND OLD.failed_attempts < 5 AND NEW.status = 'ACTIVE' THEN
        SET NEW.status = 'LOCKED';
        SET NEW.locked_until = DATE_ADD(UTC_TIMESTAMP(), INTERVAL 15 MINUTE);
    END IF;
END$$

DELIMITER ;
