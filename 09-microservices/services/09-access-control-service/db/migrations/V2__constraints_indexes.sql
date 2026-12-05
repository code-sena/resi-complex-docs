-- V2__constraints_indexes.sql
-- Servicio: 09-access-control-service (resi-complex)
-- Responsable: @julianlp-hub
-- Declara llaves foraneas internas (cero FK entre servicios), CHECK, UNIQUE,
-- indices justificados, vista v_active_visits y triggers de integridad de estado.

USE access_control_db;

-- ============================================================================
-- 1. Llaves foraneas internas (solo dentro de access_control_db)
-- ============================================================================

-- FR22: si se elimina una preautorizacion, la visita historica conserva su registro.
ALTER TABLE visits
    ADD CONSTRAINT fk_visits_visitor_preauthorizations
        FOREIGN KEY (preauthorization_id)
        REFERENCES visitor_preauthorizations (id)
        ON DELETE SET NULL
        ON UPDATE RESTRICT;

-- FR13: el registro vehicular pertenece exclusivamente a su visita.
ALTER TABLE visitor_vehicles
    ADD CONSTRAINT fk_visitor_vehicles_visits
        FOREIGN KEY (visit_id)
        REFERENCES visits (id)
        ON DELETE CASCADE
        ON UPDATE RESTRICT;

-- FR12: la asignacion de zonas autorizadas depende de la visita y de una zona valida.
ALTER TABLE visit_access_zones
    ADD CONSTRAINT fk_visit_access_zones_visits
        FOREIGN KEY (visit_id)
        REFERENCES visits (id)
        ON DELETE CASCADE
        ON UPDATE RESTRICT,
    ADD CONSTRAINT fk_visit_access_zones_access_zones
        FOREIGN KEY (zone_id)
        REFERENCES access_zones (id)
        ON DELETE RESTRICT
        ON UPDATE RESTRICT;

-- ============================================================================
-- 2. Restricciones de unicidad (UNIQUE)
-- ============================================================================

-- FR13: relacion 1:1 opcional (cada visita registra a lo sumo un vehiculo).
ALTER TABLE visitor_vehicles
    ADD CONSTRAINT uq_visitor_vehicles_visit_id UNIQUE (visit_id);

-- FR12: cada zona fisica del conjunto tiene un codigo operativo unico.
ALTER TABLE access_zones
    ADD CONSTRAINT uq_access_zones_zone_code UNIQUE (zone_code);

-- ============================================================================
-- 3. Restricciones de dominio y reglas de negocio (CHECK)
-- ============================================================================

-- BR-13: clasificacion obligatoria del visitante; FR14: salida no anterior al ingreso.
ALTER TABLE visits
    ADD CONSTRAINT chk_visits_visitor_type
        CHECK (visitor_type IN ('PERSONAL', 'COMMERCIAL_CLIENT')),
    ADD CONSTRAINT chk_visits_status
        CHECK (status IN ('ACTIVE', 'COMPLETED')),
    ADD CONSTRAINT chk_visits_exit_at
        CHECK (exit_at IS NULL OR exit_at >= entry_at);

-- FR13: placa minima de 5 caracteres y categoria vehicular controlada.
ALTER TABLE visitor_vehicles
    ADD CONSTRAINT chk_visitor_vehicles_plate
        CHECK (CHAR_LENGTH(plate_number) >= 5),
    ADD CONSTRAINT chk_visitor_vehicles_type
        CHECK (vehicle_type IN ('CAR', 'MOTORCYCLE', 'BICYCLE', 'TRUCK', 'OTHER'));

-- FR22: ciclo de vida controlado de preautorizaciones.
ALTER TABLE visitor_preauthorizations
    ADD CONSTRAINT chk_preauth_status
        CHECK (status IN ('PENDING', 'USED', 'EXPIRED', 'CANCELLED'));

-- FR12: categorias validas de zonas del conjunto mixto.
ALTER TABLE access_zones
    ADD CONSTRAINT chk_access_zones_type
        CHECK (zone_type IN ('RESIDENTIAL', 'COMMERCIAL', 'COMMON_AREA', 'PARKING'));

-- FR15-FR16 / BR-14: tipo de paquete, estado y entrega no anterior a recepcion.
ALTER TABLE correspondence
    ADD CONSTRAINT chk_correspondence_package_type
        CHECK (package_type IN ('ENVELOPE', 'BOX', 'FOOD_DELIVERY', 'OTHER')),
    ADD CONSTRAINT chk_correspondence_status
        CHECK (status IN ('PENDING_PICKUP', 'DELIVERED')),
    ADD CONSTRAINT chk_correspondence_delivered_at
        CHECK (delivered_at IS NULL OR delivered_at >= received_at);

-- ============================================================================
-- 4. Indices justificados (FK internas y filtros frecuentes de porteria)
-- ============================================================================

CREATE INDEX idx_visits_status_entry_at
    ON visits (status, entry_at);

CREATE INDEX idx_visits_unit_id
    ON visits (unit_id);

CREATE INDEX idx_visits_preauthorization_id
    ON visits (preauthorization_id);

CREATE INDEX idx_visitor_vehicles_plate_number
    ON visitor_vehicles (plate_number);

CREATE INDEX idx_preauth_unit_valid_status
    ON visitor_preauthorizations (unit_id, valid_date, status);

CREATE INDEX idx_correspondence_unit_status
    ON correspondence (unit_id, status);

CREATE INDEX idx_visit_access_zones_zone_id
    ON visit_access_zones (zone_id);

-- ============================================================================
-- 5. Vista de negocio (tablero de porteria sin exponer documento completo)
-- ============================================================================

-- FR14: visitas activas en el conjunto con placa opcional y documento enmascarado.
CREATE VIEW v_active_visits AS
SELECT
    v.id AS visit_id,
    v.unit_id,
    v.visitor_name,
    CONCAT('****', RIGHT(v.document_number, 4)) AS masked_document,
    v.visitor_type,
    v.entry_at,
    vv.plate_number,
    vv.vehicle_type
FROM visits v
LEFT JOIN visitor_vehicles vv
    ON vv.visit_id = v.id
   AND vv.deleted_at IS NULL
WHERE v.status = 'ACTIVE'
  AND v.deleted_at IS NULL;

-- Vista de correspondencia pendiente sin exponer pickup_pin_hash.
CREATE VIEW v_pending_correspondence AS
SELECT
    c.id AS correspondence_id,
    c.unit_id,
    c.recipient_name,
    c.package_type,
    c.courier_name,
    c.status,
    c.received_at
FROM correspondence c
WHERE c.status = 'PENDING_PICKUP'
  AND c.deleted_at IS NULL;

-- ============================================================================
-- 6. Disparador (TRIGGER) de integridad de transicion de estado
-- ============================================================================

-- FR14: al marcar una visita como COMPLETED, garantiza exit_at y actualiza updated_at.
DELIMITER $$

CREATE TRIGGER trg_visits_before_update
BEFORE UPDATE ON visits
FOR EACH ROW
BEGIN
    IF NEW.status = 'COMPLETED' AND NEW.exit_at IS NULL THEN
        SET NEW.exit_at = CURRENT_TIMESTAMP;
    END IF;
    SET NEW.updated_at = CURRENT_TIMESTAMP;
END$$

DELIMITER ;
