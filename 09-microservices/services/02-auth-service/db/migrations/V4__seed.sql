-- V4__seed.sql
-- Servicio: 02-auth-service (iam-service) · Motor: MySQL 8.0
-- Datos de prueba 100 % ficticios (>= 5 filas en todas las tablas principales e intermedias).
-- Los valores password_hash y token_hash son cadenas ficticias de 60 caracteres con formato BCrypt.

USE iam_db;

-- 1. Catalogo de los 5 roles canonicos (5 filas)
INSERT INTO iam_db.roles (id, code, name, description, is_system) VALUES
    ('10000000-0000-4000-8000-000000000001', 'ADMINISTRATOR',     'Administrador',         'Gestion integral del conjunto, cuentas y configuracion', TRUE),
    ('10000000-0000-4000-8000-000000000002', 'BOARD',             'Consejo Directivo',     'Aprobacion de egresos extraordinarios y consulta de reportes', TRUE),
    ('10000000-0000-4000-8000-000000000003', 'PERSON',            'Residente / Propietario', 'Consulta de unidad, cuotas, comunicados y solicitudes propias', TRUE),
    ('10000000-0000-4000-8000-000000000004', 'MAINTENANCE_STAFF', 'Personal Mantenimiento', 'Ejecucion y cierre de ordenes de mantenimiento asignadas', TRUE),
    ('10000000-0000-4000-8000-000000000005', 'SECURITY_GUARD',    'Vigilante Porteria',    'Registro de visitantes, ingresos vehiculares y correspondencia', TRUE);

-- 2. Catalogo de permisos granulares RBAC (8 filas)
INSERT INTO iam_db.permissions (id, code, resource, action, description) VALUES
    ('20000000-0000-4000-8000-000000000001', 'users:manage',        'users',       'manage',  'Crear, activar, inactivar y asignar roles a usuarios'),
    ('20000000-0000-4000-8000-000000000002', 'units:read',          'units',       'read',    'Consultar catalogo y detalle de unidades residenciales'),
    ('20000000-0000-4000-8000-000000000003', 'units:manage',        'units',       'manage',  'Administrar torres, apartamentos y locales comerciales'),
    ('20000000-0000-4000-8000-000000000004', 'billing:read',        'billing',     'read',    'Consultar cuotas de administracion y comprobantes de pago'),
    ('20000000-0000-4000-8000-000000000005', 'billing:approve',     'billing',     'approve', 'Aprobar gastos financieros y presupuestos del consejo'),
    ('20000000-0000-4000-8000-000000000006', 'maintenance:update',  'maintenance', 'update',  'Actualizar avance y cierre de tickets de mantenimiento'),
    ('20000000-0000-4000-8000-000000000007', 'visits:create',       'visits',      'create',  'Registrar ingresos, salidas de visitantes y paqueteria'),
    ('20000000-0000-4000-8000-000000000008', 'reports:export',      'reports',     'export',  'Exportar reportes consolidados de gestion financiera y cartera');

-- 3. Cuentas de usuario ficticias (6 filas)
INSERT INTO iam_db.users (
    id, email, password_hash, person_id, status, email_verified, failed_attempts
) VALUES
    ('30000000-0000-4000-8000-000000000001', 'admin.demo@resicomplex.local',       '$2a$12$DemoSaltHashValue0000000000000000000000000000000000001', NULL,                                   'ACTIVE',             TRUE,  0),
    ('30000000-0000-4000-8000-000000000002', 'consejo.demo@resicomplex.local',     '$2a$12$DemoSaltHashValue0000000000000000000000000000000000002', '90000000-0000-4000-8000-000000000102', 'ACTIVE',             TRUE,  0),
    ('30000000-0000-4000-8000-000000000003', 'residente1.demo@resicomplex.local',  '$2a$12$DemoSaltHashValue0000000000000000000000000000000000003', '90000000-0000-4000-8000-000000000103', 'ACTIVE',             TRUE,  1),
    ('30000000-0000-4000-8000-000000000004', 'residente2.demo@resicomplex.local',  '$2a$12$DemoSaltHashValue0000000000000000000000000000000000004', '90000000-0000-4000-8000-000000000104', 'PENDING_ACTIVATION', FALSE, 0),
    ('30000000-0000-4000-8000-000000000005', 'tecnico.demo@resicomplex.local',     '$2a$12$DemoSaltHashValue0000000000000000000000000000000000005', NULL,                                   'ACTIVE',             TRUE,  0),
    ('30000000-0000-4000-8000-000000000006', 'porteria.demo@resicomplex.local',    '$2a$12$DemoSaltHashValue0000000000000000000000000000000000006', NULL,                                   'ACTIVE',             TRUE,  0);

-- 4. Asignaciones usuario-rol (6 filas)
INSERT INTO iam_db.user_roles (user_id, role_id, created_by) VALUES
    ('30000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000001'),
    ('30000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000002', '30000000-0000-4000-8000-000000000001'),
    ('30000000-0000-4000-8000-000000000003', '10000000-0000-4000-8000-000000000003', '30000000-0000-4000-8000-000000000001'),
    ('30000000-0000-4000-8000-000000000004', '10000000-0000-4000-8000-000000000003', '30000000-0000-4000-8000-000000000001'),
    ('30000000-0000-4000-8000-000000000005', '10000000-0000-4000-8000-000000000004', '30000000-0000-4000-8000-000000000001'),
    ('30000000-0000-4000-8000-000000000006', '10000000-0000-4000-8000-000000000005', '30000000-0000-4000-8000-000000000001');

-- 5. Asignaciones rol-permiso (10 filas)
INSERT INTO iam_db.role_permissions (role_id, permission_id, created_by) VALUES
    ('10000000-0000-4000-8000-000000000001', '20000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000001'),
    ('10000000-0000-4000-8000-000000000001', '20000000-0000-4000-8000-000000000003', '30000000-0000-4000-8000-000000000001'),
    ('10000000-0000-4000-8000-000000000001', '20000000-0000-4000-8000-000000000008', '30000000-0000-4000-8000-000000000001'),
    ('10000000-0000-4000-8000-000000000002', '20000000-0000-4000-8000-000000000004', '30000000-0000-4000-8000-000000000001'),
    ('10000000-0000-4000-8000-000000000002', '20000000-0000-4000-8000-000000000005', '30000000-0000-4000-8000-000000000001'),
    ('10000000-0000-4000-8000-000000000002', '20000000-0000-4000-8000-000000000008', '30000000-0000-4000-8000-000000000001'),
    ('10000000-0000-4000-8000-000000000003', '20000000-0000-4000-8000-000000000002', '30000000-0000-4000-8000-000000000001'),
    ('10000000-0000-4000-8000-000000000003', '20000000-0000-4000-8000-000000000004', '30000000-0000-4000-8000-000000000001'),
    ('10000000-0000-4000-8000-000000000004', '20000000-0000-4000-8000-000000000006', '30000000-0000-4000-8000-000000000001'),
    ('10000000-0000-4000-8000-000000000005', '20000000-0000-4000-8000-000000000007', '30000000-0000-4000-8000-000000000001');

-- 6. Tokens de refresco rotativos ficticios (6 filas, incluyendo cadena de rotacion)
INSERT INTO iam_db.refresh_tokens (
    id, user_id, token_hash, family_id, revoked, replaced_by, client_ip, expires_at
) VALUES
    ('40000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000001', '$2a$12$DemoRefreshTokenHash0000000000000000000000000000000001', 'f0000000-0000-4000-8000-000000000001', FALSE, NULL, '192.0.2.10', DATE_ADD(CURRENT_TIMESTAMP, INTERVAL 7 DAY)),
    ('40000000-0000-4000-8000-000000000002', '30000000-0000-4000-8000-000000000002', '$2a$12$DemoRefreshTokenHash0000000000000000000000000000000002', 'f0000000-0000-4000-8000-000000000002', FALSE, NULL, '192.0.2.11', DATE_ADD(CURRENT_TIMESTAMP, INTERVAL 7 DAY)),
    ('40000000-0000-4000-8000-000000000003', '30000000-0000-4000-8000-000000000003', '$2a$12$DemoRefreshTokenHash0000000000000000000000000000000003', 'f0000000-0000-4000-8000-000000000003', FALSE, NULL, '192.0.2.12', DATE_ADD(CURRENT_TIMESTAMP, INTERVAL 7 DAY)),
    ('40000000-0000-4000-8000-000000000004', '30000000-0000-4000-8000-000000000003', '$2a$12$DemoRefreshTokenHash0000000000000000000000000000000004', 'f0000000-0000-4000-8000-000000000003', TRUE,  '40000000-0000-4000-8000-000000000003', '192.0.2.12', DATE_ADD(CURRENT_TIMESTAMP, INTERVAL 6 DAY)),
    ('40000000-0000-4000-8000-000000000005', '30000000-0000-4000-8000-000000000005', '$2a$12$DemoRefreshTokenHash0000000000000000000000000000000005', 'f0000000-0000-4000-8000-000000000005', FALSE, NULL, '192.0.2.13', DATE_ADD(CURRENT_TIMESTAMP, INTERVAL 7 DAY)),
    ('40000000-0000-4000-8000-000000000006', '30000000-0000-4000-8000-000000000006', '$2a$12$DemoRefreshTokenHash0000000000000000000000000000000006', 'f0000000-0000-4000-8000-000000000006', FALSE, NULL, '192.0.2.14', DATE_ADD(CURRENT_TIMESTAMP, INTERVAL 7 DAY));

-- 7. Eventos Transactional Outbox ficticios (5 filas)
INSERT INTO iam_db.outbox (
    id, event_id, event_type, aggregate_type, aggregate_id, payload, routing_key, status, retry_count
) VALUES
    ('50000000-0000-4000-8000-000000000001', 'e0000000-0000-4000-8000-000000000001', 'UserRegistered', 'User', '30000000-0000-4000-8000-000000000001', JSON_OBJECT('userId', '30000000-0000-4000-8000-000000000001', 'role', 'ADMINISTRATOR', 'status', 'ACTIVE'), 'iam.user.registered', 'PUBLISHED', 0),
    ('50000000-0000-4000-8000-000000000002', 'e0000000-0000-4000-8000-000000000002', 'UserRegistered', 'User', '30000000-0000-4000-8000-000000000002', JSON_OBJECT('userId', '30000000-0000-4000-8000-000000000002', 'role', 'BOARD', 'status', 'ACTIVE'), 'iam.user.registered', 'PUBLISHED', 0),
    ('50000000-0000-4000-8000-000000000003', 'e0000000-0000-4000-8000-000000000003', 'UserActivated',  'User', '30000000-0000-4000-8000-000000000003', JSON_OBJECT('userId', '30000000-0000-4000-8000-000000000003', 'role', 'PERSON', 'status', 'ACTIVE'), 'iam.user.activated',  'PUBLISHED', 0),
    ('50000000-0000-4000-8000-000000000004', 'e0000000-0000-4000-8000-000000000004', 'UserRegistered', 'User', '30000000-0000-4000-8000-000000000004', JSON_OBJECT('userId', '30000000-0000-4000-8000-000000000004', 'role', 'PERSON', 'status', 'PENDING_ACTIVATION'), 'iam.user.registered', 'PENDING', 0),
    ('50000000-0000-4000-8000-000000000005', 'e0000000-0000-4000-8000-000000000005', 'UserActivated',  'User', '30000000-0000-4000-8000-000000000005', JSON_OBJECT('userId', '30000000-0000-4000-8000-000000000005', 'role', 'MAINTENANCE_STAFF', 'status', 'ACTIVE'), 'iam.user.activated', 'PENDING', 1);
