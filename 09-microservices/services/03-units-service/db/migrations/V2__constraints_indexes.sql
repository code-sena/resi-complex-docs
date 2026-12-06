-- ============================================================================
-- V2__constraints_indexes.sql
-- Servicio: 03-units-service (alcance conjunto con 04-people-service)
-- Autora: @AlexandraVargass | Guia 2 (RAP 593107 - Artefacto D2)
-- Proposito: Declarar llaves foraneas internas con ON DELETE, restricciones
--            UNIQUE y CHECK con nombre, indices justificados, vista operativa,
--            funcion de conteo y disparadores BEFORE UPDATE.
-- ============================================================================

USE units_db;

-- ----------------------------------------------------------------------------
-- 1. Llaves foraneas internas (CERO FKs hacia otros microservicios, ADR-004)
-- ----------------------------------------------------------------------------

-- FR04 / BR-04: no se permite eliminar una unidad si tiene perfil comercial asociado.
ALTER TABLE units_db.commercial_establishments
    ADD CONSTRAINT fk_commercial_establishments_units
        FOREIGN KEY (unit_id) REFERENCES units_db.units (id)
        ON DELETE RESTRICT ON UPDATE RESTRICT;

-- HU-PPL-001: si se elimina una persona, sus telefonos dependen totalmente de ella.
ALTER TABLE units_db.person_phones
    ADD CONSTRAINT fk_person_phones_persons
        FOREIGN KEY (person_id) REFERENCES units_db.persons (id)
        ON DELETE CASCADE ON UPDATE RESTRICT;

-- FR21 / BR-07: no se borra una persona con historial de ocupacion registrado.
ALTER TABLE units_db.unit_occupancies
    ADD CONSTRAINT fk_unit_occupancies_persons
        FOREIGN KEY (person_id) REFERENCES units_db.persons (id)
        ON DELETE RESTRICT ON UPDATE RESTRICT;

-- ----------------------------------------------------------------------------
-- 2. Restricciones UNIQUE con nombre (prefijo uq_)
-- ----------------------------------------------------------------------------

-- FR02: la nomenclatura visible de cada unidad es unica en el conjunto.
ALTER TABLE units_db.units
    ADD CONSTRAINT uq_units_unit_number UNIQUE (unit_number);

-- FR04 / BR-04: relacion 1:1 estricta entre unidad comercial y establecimiento.
ALTER TABLE units_db.commercial_establishments
    ADD CONSTRAINT uq_commercial_establishments_unit_id UNIQUE (unit_id);

-- FR21: documento de identidad y correo unicos en el padron de personas.
ALTER TABLE units_db.persons
    ADD CONSTRAINT uq_persons_document_number UNIQUE (document_number),
    ADD CONSTRAINT uq_persons_email           UNIQUE (email);

-- 1FN: una misma persona no puede repetir dos veces el mismo numero telefonico.
ALTER TABLE units_db.person_phones
    ADD CONSTRAINT uq_person_phones_person_number UNIQUE (person_id, phone_number);

-- FR21: evita duplicar el mismo inicio de ocupacion para la misma persona y unidad.
ALTER TABLE units_db.unit_occupancies
    ADD CONSTRAINT uq_unit_occupancies_person_unit_start
        UNIQUE (person_id, unit_id, start_date);

-- ADR-005: idempotencia de eventos publicados en la tabla outbox.
ALTER TABLE units_db.outbox
    ADD CONSTRAINT uq_outbox_event_id UNIQUE (event_id);

-- ----------------------------------------------------------------------------
-- 3. Restricciones CHECK con nombre (prefijo chk_)
-- ----------------------------------------------------------------------------

-- FR02 / FR09: clasificacion estricta residencial vs. comercial y ciclo de estado.
ALTER TABLE units_db.units
    ADD CONSTRAINT chk_units_unit_type
        CHECK (unit_type IN ('RESIDENTIAL', 'COMMERCIAL')),
    ADD CONSTRAINT chk_units_status
        CHECK (status IN ('OCCUPIED', 'VACANT', 'INACTIVE'));

-- BR-04 / FR04: la hora de cierre comercial debe ser posterior a la de apertura.
ALTER TABLE units_db.commercial_establishments
    ADD CONSTRAINT chk_commercial_establishments_hours
        CHECK (closing_time > opening_time);

-- BR-06 / FR21: tipos de documento validos, subtipos de persona y estado.
ALTER TABLE units_db.persons
    ADD CONSTRAINT chk_persons_document_type
        CHECK (document_type IN ('CC', 'CE', 'NIT', 'PASSPORT')),
    ADD CONSTRAINT chk_persons_person_type
        CHECK (person_type IN ('RESIDENT', 'COMMERCIAL_OWNER', 'COMMERCIAL_TENANT')),
    ADD CONSTRAINT chk_persons_status
        CHECK (status IN ('ACTIVE', 'INACTIVE'));

-- HU-PPL-001: canales telefonicos permitidos.
ALTER TABLE units_db.person_phones
    ADD CONSTRAINT chk_person_phones_type
        CHECK (phone_type IN ('MOBILE', 'LANDLINE', 'WHATSAPP'));

-- BR-07 / HU-PPL-002: tipo de vinculo, vigencia y coherencia de fechas de contrato.
ALTER TABLE units_db.unit_occupancies
    ADD CONSTRAINT chk_unit_occupancies_type
        CHECK (occupancy_type IN ('OWNER', 'TENANT')),
    ADD CONSTRAINT chk_unit_occupancies_status
        CHECK (status IN ('ACTIVE', 'INACTIVE')),
    ADD CONSTRAINT chk_unit_occupancies_dates
        CHECK (end_date IS NULL OR end_date >= start_date);

-- ADR-005: estados validos del despachador outbox y reintentos no negativos.
ALTER TABLE units_db.outbox
    ADD CONSTRAINT chk_outbox_status
        CHECK (status IN ('PENDING', 'PUBLISHED', 'FAILED')),
    ADD CONSTRAINT chk_outbox_retry_count
        CHECK (retry_count >= 0);

-- ----------------------------------------------------------------------------
-- 4. Indices justificados por consultas del servicio (prefijo idx_)
-- ----------------------------------------------------------------------------

CREATE INDEX idx_units_type_status
    ON units_db.units (unit_type, status);

CREATE INDEX idx_units_deleted_at
    ON units_db.units (deleted_at);

CREATE INDEX idx_commercial_establishments_deleted_at
    ON units_db.commercial_establishments (deleted_at);

CREATE INDEX idx_persons_type_status
    ON units_db.persons (person_type, status);

CREATE INDEX idx_person_phones_person_id
    ON units_db.person_phones (person_id);

CREATE INDEX idx_unit_occupancies_unit_status
    ON units_db.unit_occupancies (unit_id, status);

CREATE INDEX idx_unit_occupancies_person_status
    ON units_db.unit_occupancies (person_id, status);

CREATE INDEX idx_outbox_status_created_at
    ON units_db.outbox (status, created_at);

-- ----------------------------------------------------------------------------
-- 5. Funcion y disparadores (mantienen updated_at y calculan ocupacion activa)
-- ----------------------------------------------------------------------------

DELIMITER $$

CREATE FUNCTION units_db.fn_active_occupants_by_unit(p_unit_id CHAR(36))
RETURNS INT
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_total INT DEFAULT 0;
    SELECT COUNT(*)
      INTO v_total
      FROM units_db.unit_occupancies uo
     WHERE uo.unit_id = p_unit_id
       AND uo.status = 'ACTIVE'
       AND uo.deleted_at IS NULL;
    RETURN v_total;
END$$

CREATE TRIGGER units_db.trg_units_before_update
BEFORE UPDATE ON units_db.units
FOR EACH ROW
BEGIN
    SET NEW.updated_at = CURRENT_TIMESTAMP;
END$$

CREATE TRIGGER units_db.trg_persons_before_update
BEFORE UPDATE ON units_db.persons
FOR EACH ROW
BEGIN
    SET NEW.updated_at = CURRENT_TIMESTAMP;
END$$

DELIMITER ;

-- ----------------------------------------------------------------------------
-- 6. Vista operativa sin exposicion de datos personales (Ley 1581)
-- ----------------------------------------------------------------------------

CREATE OR REPLACE VIEW units_db.v_active_units_directory AS
SELECT
    u.id                                            AS unit_id,
    u.unit_number,
    u.block_tower,
    u.unit_type,
    u.status                                        AS unit_status,
    ce.business_name,
    ce.business_type,
    ce.opening_time,
    ce.closing_time,
    COUNT(CASE WHEN uo.status = 'ACTIVE' AND uo.deleted_at IS NULL THEN 1 END) AS active_occupants
FROM units_db.units u
LEFT JOIN units_db.commercial_establishments ce
       ON ce.unit_id = u.id AND ce.deleted_at IS NULL
LEFT JOIN units_db.unit_occupancies uo
       ON uo.unit_id = u.id
WHERE u.deleted_at IS NULL
GROUP BY
    u.id,
    u.unit_number,
    u.block_tower,
    u.unit_type,
    u.status,
    ce.business_name,
    ce.business_type,
    ce.opening_time,
    ce.closing_time;
