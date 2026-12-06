-- ============================================================================
-- pruebas.sql
-- Servicio: 03-units-service (alcance conjunto con 04-people-service)
-- Autora: @AlexandraVargass | Guia 2 (RAP 593107 - Artefacto D5)
-- Ejecucion:
--   docker compose exec -T units-service-db sh -c "mysql --force -t -u units_verifier units_db < /tests/pruebas.sql 2>&1"
-- Nota: Los mensajes ERROR en P1 a P5 son el resultado ESPERADO y demuestran
--       que las restricciones (CHECK, UNIQUE, FK) y los roles funcionan.
-- ============================================================================

USE units_db;

SELECT '== P1 Violacion CHECK: unit_type invalido (se espera ERROR chk_units_unit_type)' AS prueba;
INSERT INTO units_db.units (
    id, unit_number, block_tower, unit_type, status, created_by, updated_by
) VALUES (
    '99999999-9999-4999-8999-999999999901', 'Bodega 99', 'Torre Z', 'INDUSTRIAL', 'VACANT',
    '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000001'
);

SELECT '== P2 Violacion UNIQUE: unit_number repetido (se espera ERROR uq_units_unit_number)' AS prueba;
INSERT INTO units_db.units (
    id, unit_number, block_tower, unit_type, status, created_by, updated_by
) VALUES (
    '99999999-9999-4999-8999-999999999902', 'Apto 101', 'Torre A', 'RESIDENTIAL', 'OCCUPIED',
    '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000001'
);

SELECT '== P3 Violacion FK: unidad inexistente en establecimiento comercial (se espera ERROR fk_commercial_establishments_units)' AS prueba;
INSERT INTO units_db.commercial_establishments (
    id, unit_id, business_name, business_type, opening_time, closing_time, created_by, updated_by
) VALUES (
    '99999999-9999-4999-8999-999999999903', '99999999-0000-4000-8000-000000000000',
    'Local Fantasma', 'Comercio', '08:00:00', '18:00:00',
    '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000001'
);

SELECT '== P4 Violacion CHECK: hora de cierre anterior a apertura (se espera ERROR chk_commercial_establishments_hours)' AS prueba;
INSERT INTO units_db.commercial_establishments (
    id, unit_id, business_name, business_type, opening_time, closing_time, created_by, updated_by
) VALUES (
    '99999999-9999-4999-8999-999999999904', '11111111-1111-4111-8111-111111111101',
    'Horario Invalido', 'Comercio', '20:00:00', '08:00:00',
    '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000001'
);

SELECT '== P5a Permisos NEGADOS con SET ROLE units_readonly_role (se esperan 2 ERROR command denied en tablas base)' AS prueba;
SET ROLE 'units_readonly_role';
INSERT INTO units_db.units (
    id, unit_number, block_tower, unit_type, status, created_by, updated_by
) VALUES (
    '99999999-9999-4999-8999-999999999905', 'Apto Intruso', 'Torre X', 'RESIDENTIAL', 'VACANT',
    '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000001'
);
SELECT COUNT(*) AS intento_leer_pii FROM units_db.persons;

SELECT '== P5b Permiso PERMITIDO con units_readonly_role: lectura de vista sin PII' AS prueba;
SELECT unit_number, unit_type, unit_status, business_name, active_occupants
  FROM units_db.v_active_units_directory
 ORDER BY unit_number;

SELECT '== P5c Regreso a units_app_role y prueba de DELETE fisico prohibido (se espera ERROR DELETE command denied)' AS prueba;
SET ROLE 'units_app_role';
DELETE FROM units_db.units WHERE unit_number = 'Apto 102';

SELECT '== P6 Transaccion con ROLLBACK: el estado de Apto 102 vuelve intacto a VACANT' AS prueba;
SELECT unit_number, status AS estado_inicial FROM units_db.units WHERE unit_number = 'Apto 102';
START TRANSACTION;
UPDATE units_db.units SET status = 'OCCUPIED' WHERE unit_number = 'Apto 102';
SELECT unit_number, status AS estado_en_transaccion FROM units_db.units WHERE unit_number = 'Apto 102';
ROLLBACK;
SELECT unit_number, status AS estado_tras_rollback FROM units_db.units WHERE unit_number = 'Apto 102';

SELECT '== P7 Transaccion atomica con COMMIT: nueva unidad Apto 301 + evento UnitRegistered en outbox' AS prueba;
START TRANSACTION;
INSERT INTO units_db.units (
    id, unit_number, block_tower, unit_type, status, created_by, updated_by
) VALUES (
    '11111111-1111-4111-8111-111111111109', 'Apto 301', 'Torre C', 'RESIDENTIAL', 'OCCUPIED',
    '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000001'
);
INSERT INTO units_db.outbox (
    id, event_id, aggregate_id, aggregate_type, event_type, payload, routing_key, status, created_by, updated_by
) VALUES (
    '66666666-6666-4666-8666-666666666606', '77777777-7777-4777-8777-777777777706',
    '11111111-1111-4111-8111-111111111109', 'Unit', 'UnitRegistered',
    JSON_OBJECT('unitId', '11111111-1111-4111-8111-111111111109', 'unitNumber', 'Apto 301'),
    'units.unit.registered', 'PENDING',
    '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000001'
);
COMMIT;
SELECT u.unit_number, o.event_type, o.status AS outbox_status
  FROM units_db.units u
  JOIN units_db.outbox o ON o.aggregate_id = u.id
 WHERE u.unit_number = 'Apto 301';

SELECT '== P8 Verificacion de disparador BEFORE UPDATE y funcion fn_active_occupants_by_unit' AS prueba;
SELECT DO_SLEEP.resultado,
       units_db.fn_active_occupants_by_unit('11111111-1111-4111-8111-111111111101') AS ocupantes_activos_apto_101
  FROM (SELECT SLEEP(1) AS resultado) AS DO_SLEEP;
UPDATE units_db.units SET block_tower = 'Torre A Norte' WHERE unit_number = 'Apto 101';
SELECT unit_number, block_tower, (updated_at > created_at) AS trigger_actualizo_updated_at
  FROM units_db.units
 WHERE unit_number = 'Apto 101';
