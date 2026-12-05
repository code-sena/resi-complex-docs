-- pruebas.sql
-- Servicio: 09-access-control-service (resi-complex)
-- Responsable: @julianlp-hub
-- Ejecutar con mysql --force para continuar tras los ERROR esperados de P1 a P5.

USE access_control_db;

SELECT '== P1 CHECK: visitor_type invalido (se espera ERROR chk_visits_visitor_type)' AS prueba;
INSERT INTO visits (id, unit_id, logged_by, visitor_name, document_number, visitor_type, created_by)
VALUES ('90000000-0000-0000-0000-000000000001', 'bbbbbbbb-0000-0000-0000-000000000101', 'dddddddd-0000-0000-0000-000000000001', 'Prueba Tipo', '1099000001', 'PROVEEDOR_INVALIDO', 'dddddddd-0000-0000-0000-000000000001');

SELECT '== P2 CHECK: exit_at anterior a entry_at (se espera ERROR chk_visits_exit_at)' AS prueba;
INSERT INTO visits (id, unit_id, logged_by, visitor_name, document_number, visitor_type, entry_at, exit_at, status, created_by)
VALUES ('90000000-0000-0000-0000-000000000002', 'bbbbbbbb-0000-0000-0000-000000000101', 'dddddddd-0000-0000-0000-000000000001', 'Prueba Fechas', '1099000002', 'PERSONAL', '2026-12-06 15:00:00', '2026-12-06 14:00:00', 'COMPLETED', 'dddddddd-0000-0000-0000-000000000001');

SELECT '== P3 UNIQUE: zone_code repetido (se espera ERROR uq_access_zones_zone_code)' AS prueba;
INSERT INTO access_zones (id, zone_code, name, zone_type, created_by)
VALUES ('90000000-0000-0000-0000-000000000003', 'TORRE-A', 'Torre Duplicada', 'RESIDENTIAL', 'aaaaaaaa-0000-0000-0000-000000000001');

SELECT '== P4 FK: vehiculo con visit_id inexistente (se espera ERROR fk_visitor_vehicles_visits)' AS prueba;
INSERT INTO visitor_vehicles (id, visit_id, plate_number, vehicle_type, created_by)
VALUES ('90000000-0000-0000-0000-000000000004', '99999999-9999-9999-9999-999999999999', 'ERR999', 'CAR', 'dddddddd-0000-0000-0000-000000000001');

SELECT '== P5 CHECK: estado invalido en correspondence (se espera ERROR chk_correspondence_status)' AS prueba;
INSERT INTO correspondence (id, unit_id, logged_by, recipient_name, package_type, pickup_pin_hash, status, created_by)
VALUES ('90000000-0000-0000-0000-000000000005', 'bbbbbbbb-0000-0000-0000-000000000101', 'dddddddd-0000-0000-0000-000000000001', 'Prueba Estado', 'BOX', '$2a$10$dummyhash', 'PERDIDO', 'dddddddd-0000-0000-0000-000000000001');

SELECT '== P6 Permisos definidos en roles (SHOW GRANTS)' AS prueba;
SHOW GRANTS FOR 'access_control_app';
SHOW GRANTS FOR 'access_control_readonly';

SELECT '== P7 Transaccion con ROLLBACK: status de preautorizacion permanece igual' AS prueba;
SELECT id, status FROM visitor_preauthorizations WHERE id = '20000000-0000-0000-0000-000000000003';
START TRANSACTION;
UPDATE visitor_preauthorizations SET status = 'USED' WHERE id = '20000000-0000-0000-0000-000000000003';
SELECT id, status FROM visitor_preauthorizations WHERE id = '20000000-0000-0000-0000-000000000003';
ROLLBACK;
SELECT id, status FROM visitor_preauthorizations WHERE id = '20000000-0000-0000-0000-000000000003';

SELECT '== P8 Transaccion con COMMIT: visita + vehiculo + zona autorizada en una sola transaccion' AS prueba;
START TRANSACTION;
INSERT INTO visits (id, unit_id, preauthorization_id, logged_by, visitor_name, document_number, visitor_type, entry_at, status, created_by)
VALUES ('30000000-0000-0000-0000-000000000006', 'bbbbbbbb-0000-0000-0000-000000000103', '20000000-0000-0000-0000-000000000003', 'dddddddd-0000-0000-0000-000000000001', 'Andres Salazar', '1010001003', 'PERSONAL', '2026-12-05 10:00:00', 'ACTIVE', 'dddddddd-0000-0000-0000-000000000001');
INSERT INTO visitor_vehicles (id, visit_id, plate_number, vehicle_type, color, created_by)
VALUES ('40000000-0000-0000-0000-000000000006', '30000000-0000-0000-0000-000000000006', 'HJK555', 'CAR', 'PLATA', 'dddddddd-0000-0000-0000-000000000001');
INSERT INTO visit_access_zones (visit_id, zone_id, notes, created_by)
VALUES ('30000000-0000-0000-0000-000000000006', '10000000-0000-0000-0000-000000000001', 'Ingreso autorizado con preautorizacion', 'dddddddd-0000-0000-0000-000000000001');
UPDATE visitor_preauthorizations SET status = 'USED' WHERE id = '20000000-0000-0000-0000-000000000003';
COMMIT;
SELECT visit_id, visitor_name, masked_document, plate_number FROM v_active_visits WHERE visit_id = '30000000-0000-0000-0000-000000000006';

SELECT '== P9 Disparador trg_visits_before_update: al pasar a COMPLETED asigna exit_at automaticamente' AS prueba;
SELECT id, status, exit_at FROM visits WHERE id = '30000000-0000-0000-0000-000000000003';
UPDATE visits SET status = 'COMPLETED' WHERE id = '30000000-0000-0000-0000-000000000003';
SELECT id, status, exit_at IS NOT NULL AS exit_at_asignado FROM visits WHERE id = '30000000-0000-0000-0000-000000000003';
