-- V4__seed.sql
-- Servicio: 09-access-control-service (resi-complex)
-- Responsable: @julianlp-hub
-- Datos de prueba ficticios (>= 5 filas por tabla principal y filas en tabla intermedia).

USE access_control_db;

-- 1. Zonas fisicas del conjunto (5 filas)
INSERT INTO access_zones (id, zone_code, name, zone_type, requires_escort, created_by) VALUES
    ('10000000-0000-0000-0000-000000000001', 'TORRE-A',  'Torre Residencial A',      'RESIDENTIAL', FALSE, 'aaaaaaaa-0000-0000-0000-000000000001'),
    ('10000000-0000-0000-0000-000000000002', 'TORRE-B',  'Torre Residencial B',      'RESIDENTIAL', FALSE, 'aaaaaaaa-0000-0000-0000-000000000001'),
    ('10000000-0000-0000-0000-000000000003', 'COM-01',   'Plazoleta Comercial',      'COMMERCIAL',  FALSE, 'aaaaaaaa-0000-0000-0000-000000000001'),
    ('10000000-0000-0000-0000-000000000004', 'PARQ-VIS', 'Parqueadero Visitantes',   'PARKING',     FALSE, 'aaaaaaaa-0000-0000-0000-000000000001'),
    ('10000000-0000-0000-0000-000000000005', 'SAL-SOC',  'Salon Social y Terraza',   'COMMON_AREA', TRUE,  'aaaaaaaa-0000-0000-0000-000000000001');

-- 2. Preautorizaciones de residentes (5 filas)
INSERT INTO visitor_preauthorizations
    (id, unit_id, authorized_by, visitor_name, visitor_doc_id, expected_plate, valid_date, status, created_by)
VALUES
    ('20000000-0000-0000-0000-000000000001', 'bbbbbbbb-0000-0000-0000-000000000101', 'cccccccc-0000-0000-0000-000000000001', 'Carlos Mendoza',  '1010001001', 'KLM123', '2026-12-06', 'USED',      'cccccccc-0000-0000-0000-000000000001'),
    ('20000000-0000-0000-0000-000000000002', 'bbbbbbbb-0000-0000-0000-000000000102', 'cccccccc-0000-0000-0000-000000000002', 'Laura Quintero',  '1010001002', 'QWE456', '2026-12-06', 'USED',      'cccccccc-0000-0000-0000-000000000002'),
    ('20000000-0000-0000-0000-000000000003', 'bbbbbbbb-0000-0000-0000-000000000103', 'cccccccc-0000-0000-0000-000000000003', 'Andres Salazar',  '1010001003', NULL,     '2026-12-07', 'PENDING',   'cccccccc-0000-0000-0000-000000000003'),
    ('20000000-0000-0000-0000-000000000004', 'bbbbbbbb-0000-0000-0000-000000000104', 'cccccccc-0000-0000-0000-000000000004', 'Sofia Pineda',    '1010001004', 'RTY789', '2026-12-01', 'EXPIRED',   'cccccccc-0000-0000-0000-000000000004'),
    ('20000000-0000-0000-0000-000000000005', 'bbbbbbbb-0000-0000-0000-000000000105', 'cccccccc-0000-0000-0000-000000000005', 'Diego Rojas',     '1010001005', NULL,     '2026-12-08', 'CANCELLED', 'cccccccc-0000-0000-0000-000000000005');

-- 3. Visitas registradas en porteria (5 filas)
INSERT INTO visits
    (id, unit_id, preauthorization_id, logged_by, visitor_name, document_number, visitor_type, entry_at, exit_at, status, created_by)
VALUES
    ('30000000-0000-0000-0000-000000000001', 'bbbbbbbb-0000-0000-0000-000000000101', '20000000-0000-0000-0000-000000000001', 'dddddddd-0000-0000-0000-000000000001', 'Carlos Mendoza',  '1010001001', 'PERSONAL',          '2026-12-05 08:00:00', NULL,                  'ACTIVE',    'dddddddd-0000-0000-0000-000000000001'),
    ('30000000-0000-0000-0000-000000000002', 'bbbbbbbb-0000-0000-0000-000000000102', '20000000-0000-0000-0000-000000000002', 'dddddddd-0000-0000-0000-000000000001', 'Laura Quintero',  '1010001002', 'PERSONAL',          '2026-12-05 08:15:00', NULL,                  'ACTIVE',    'dddddddd-0000-0000-0000-000000000001'),
    ('30000000-0000-0000-0000-000000000003', 'bbbbbbbb-0000-0000-0000-000000000201', NULL,                                   'dddddddd-0000-0000-0000-000000000002', 'Mateo Vargas',    '1020002003', 'COMMERCIAL_CLIENT', '2026-12-05 09:00:00', NULL,                  'ACTIVE',    'dddddddd-0000-0000-0000-000000000002'),
    ('30000000-0000-0000-0000-000000000004', 'bbbbbbbb-0000-0000-0000-000000000103', NULL,                                   'dddddddd-0000-0000-0000-000000000002', 'Paula Cardenas',  '1020002004', 'PERSONAL',          '2026-12-04 10:00:00', '2026-12-04 12:30:00', 'COMPLETED', 'dddddddd-0000-0000-0000-000000000002'),
    ('30000000-0000-0000-0000-000000000005', 'bbbbbbbb-0000-0000-0000-000000000202', NULL,                                   'dddddddd-0000-0000-0000-000000000001', 'Felipe Morales',  '1020002005', 'COMMERCIAL_CLIENT', '2026-12-04 11:00:00', '2026-12-04 11:45:00', 'COMPLETED', 'dddddddd-0000-0000-0000-000000000001');

-- 4. Vehiculos de visitantes (5 filas, 1:1 con visits)
INSERT INTO visitor_vehicles (id, visit_id, plate_number, vehicle_type, color, created_by) VALUES
    ('40000000-0000-0000-0000-000000000001', '30000000-0000-0000-0000-000000000001', 'KLM123', 'CAR',        'GRIS',   'dddddddd-0000-0000-0000-000000000001'),
    ('40000000-0000-0000-0000-000000000002', '30000000-0000-0000-0000-000000000002', 'QWE456', 'MOTORCYCLE', 'NEGRO',  'dddddddd-0000-0000-0000-000000000001'),
    ('40000000-0000-0000-0000-000000000003', '30000000-0000-0000-0000-000000000003', 'ZXY987', 'CAR',        'BLANCO', 'dddddddd-0000-0000-0000-000000000002'),
    ('40000000-0000-0000-0000-000000000004', '30000000-0000-0000-0000-000000000004', 'MNB321', 'TRUCK',      'AZUL',   'dddddddd-0000-0000-0000-000000000002'),
    ('40000000-0000-0000-0000-000000000005', '30000000-0000-0000-0000-000000000005', 'VFR654', 'MOTORCYCLE', 'ROJO',   'dddddddd-0000-0000-0000-000000000001');

-- 5. Zonas autorizadas por visita - tabla intermedia N:M (6 filas)
INSERT INTO visit_access_zones (visit_id, zone_id, notes, created_by) VALUES
    ('30000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000001', 'Acceso a Torre A apto 301',       'dddddddd-0000-0000-0000-000000000001'),
    ('30000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000004', 'Bahia de parqueadero visitantes', 'dddddddd-0000-0000-0000-000000000001'),
    ('30000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000002', 'Acceso a Torre B apto 502',       'dddddddd-0000-0000-0000-000000000001'),
    ('30000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000000003', 'Cliente local comercial 01',      'dddddddd-0000-0000-0000-000000000002'),
    ('30000000-0000-0000-0000-000000000004', '10000000-0000-0000-0000-000000000005', 'Evento familiar con acompanante', 'dddddddd-0000-0000-0000-000000000002'),
    ('30000000-0000-0000-0000-000000000005', '10000000-0000-0000-0000-000000000003', 'Compra en local comercial 02',    'dddddddd-0000-0000-0000-000000000001');

-- 6. Correspondencia en porteria (5 filas; pickup_pin_hash con hashes BCrypt ficticios)
INSERT INTO correspondence
    (id, unit_id, logged_by, delivered_to, recipient_name, package_type, courier_name, description, pickup_pin_hash, status, received_at, delivered_at, created_by)
VALUES
    ('50000000-0000-0000-0000-000000000001', 'bbbbbbbb-0000-0000-0000-000000000101', 'dddddddd-0000-0000-0000-000000000001', NULL,                                   'Camila Ortiz',    'BOX',           'Servientrega', 'Caja mediana MercadoLibre',  '$2a$10$dummyhash00000000000000000000000000000000000000001', 'PENDING_PICKUP', '2026-12-06 09:00:00', NULL,                  'dddddddd-0000-0000-0000-000000000001'),
    ('50000000-0000-0000-0000-000000000002', 'bbbbbbbb-0000-0000-0000-000000000102', 'dddddddd-0000-0000-0000-000000000001', NULL,                                   'Jorge Navarro',   'ENVELOPE',      '4-72',         'Sobre bancario certificado', '$2a$10$dummyhash00000000000000000000000000000000000000002', 'PENDING_PICKUP', '2026-12-06 10:30:00', NULL,                  'dddddddd-0000-0000-0000-000000000001'),
    ('50000000-0000-0000-0000-000000000003', 'bbbbbbbb-0000-0000-0000-000000000103', 'dddddddd-0000-0000-0000-000000000002', NULL,                                   'Natalia Suarez',  'FOOD_DELIVERY', 'Rappi',        'Pedido restaurante',         '$2a$10$dummyhash00000000000000000000000000000000000000003', 'PENDING_PICKUP', '2026-12-06 12:15:00', NULL,                  'dddddddd-0000-0000-0000-000000000002'),
    ('50000000-0000-0000-0000-000000000004', 'bbbbbbbb-0000-0000-0000-000000000104', 'dddddddd-0000-0000-0000-000000000002', 'cccccccc-0000-0000-0000-000000000004', 'Ricardo Beltran', 'BOX',           'Coordinadora', 'Caja pequena farmacia',      '$2a$10$dummyhash00000000000000000000000000000000000000004', 'DELIVERED',      '2026-12-05 08:00:00', '2026-12-05 18:10:00', 'dddddddd-0000-0000-0000-000000000002'),
    ('50000000-0000-0000-0000-000000000005', 'bbbbbbbb-0000-0000-0000-000000000105', 'dddddddd-0000-0000-0000-000000000001', 'cccccccc-0000-0000-0000-000000000005', 'Elena Castano',   'OTHER',         'Interrapidisimo', 'Tubo con planos',         '$2a$10$dummyhash00000000000000000000000000000000000000005', 'DELIVERED',      '2026-12-05 09:20:00', '2026-12-05 19:00:00', 'dddddddd-0000-0000-0000-000000000001');
