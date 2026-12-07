-- pruebas.sql
-- Servicio: 02-auth-service (iam_db) · Motor: MySQL 8.0
-- Se ejecuta con: mysql --force -t -u iam_verifier iam_db < /tests/pruebas.sql
-- Los ERROR de P1 a P5 son el resultado ESPERADO: demuestran restricciones y minimo privilegio.

USE iam_db;
SET ROLE 'iam_app_role';

SELECT '== P1 CHECK: estado invalido en users (se espera ERROR chk_users_status)' AS prueba;
INSERT INTO iam_db.users (id, email, password_hash, status)
VALUES (
    '30000000-0000-4000-8000-000000000091',
    'estado.invalido@resicomplex.local',
    '$2a$12$DemoSaltHashValue0000000000000000000000000000000000091',
    'SUPERADMIN'
);

SELECT '== P2 CHECK: intentos fallidos negativos (se espera ERROR chk_users_failed_attempts)' AS prueba;
INSERT INTO iam_db.users (id, email, password_hash, status, failed_attempts)
VALUES (
    '30000000-0000-4000-8000-000000000092',
    'intentos.negativos@resicomplex.local',
    '$2a$12$DemoSaltHashValue0000000000000000000000000000000000092',
    'ACTIVE',
    -2
);

SELECT '== P3 UNIQUE: correo duplicado en users (se espera ERROR uq_users_email)' AS prueba;
INSERT INTO iam_db.users (id, email, password_hash, status)
VALUES (
    '30000000-0000-4000-8000-000000000093',
    'admin.demo@resicomplex.local',
    '$2a$12$DemoSaltHashValue0000000000000000000000000000000000093',
    'ACTIVE'
);

SELECT '== P4 FK: refresh_token con user_id inexistente (se espera ERROR fk_refresh_tokens_users)' AS prueba;
INSERT INTO iam_db.refresh_tokens (id, user_id, token_hash, family_id, expires_at)
VALUES (
    '40000000-0000-4000-8000-000000000099',
    '99999999-9999-4999-8999-999999999999',
    '$2a$12$DemoRefreshTokenHash0000000000000000000000000000000099',
    'f0000000-0000-4000-8000-000000000099',
    DATE_ADD(CURRENT_TIMESTAMP, INTERVAL 7 DAY)
);

SELECT '== P5a Permisos NEGADOS: iam_audit_readonly_role intenta leer users.password_hash e insertar en roles' AS prueba;
SET ROLE 'iam_audit_readonly_role';
SELECT email, password_hash FROM iam_db.users LIMIT 1;
INSERT INTO iam_db.roles (id, code, name, description)
VALUES ('10000000-0000-4000-8000-000000000099', 'PERSON', 'Intruso', 'No permitido');

SELECT '== P5b Permisos PERMITIDOS: iam_audit_readonly_role consulta la vista segura v_active_user_roles' AS prueba;
SELECT email_masked, role_code, status
FROM iam_db.v_active_user_roles
ORDER BY role_code, email_masked;

SELECT '== P5c Minimo privilegio iam_app_role: DELETE fisico negado sobre users (se espera ERROR command denied)' AS prueba;
SET ROLE 'iam_app_role';
DELETE FROM iam_db.users WHERE id = '30000000-0000-4000-8000-000000000004';

SELECT '== P6 Transaccion con ROLLBACK: failed_attempts regresa a su valor original (1)' AS prueba;
SELECT email, failed_attempts FROM iam_db.users WHERE id = '30000000-0000-4000-8000-000000000003';
START TRANSACTION;
UPDATE iam_db.users SET failed_attempts = 4 WHERE id = '30000000-0000-4000-8000-000000000003';
SELECT email, failed_attempts AS dentro_de_tx FROM iam_db.users WHERE id = '30000000-0000-4000-8000-000000000003';
ROLLBACK;
SELECT email, failed_attempts AS tras_rollback FROM iam_db.users WHERE id = '30000000-0000-4000-8000-000000000003';

SELECT '== P7 Transaccion con COMMIT: registro atomico de usuario + asignacion de rol + evento outbox' AS prueba;
START TRANSACTION;
INSERT INTO iam_db.users (id, email, password_hash, person_id, status)
VALUES (
    '30000000-0000-4000-8000-000000000007',
    '  Nuevo.Residente@ResiComplex.LOCAL ',
    '$2a$12$DemoSaltHashValue0000000000000000000000000000000000007',
    '90000000-0000-4000-8000-000000000107',
    'PENDING_ACTIVATION'
);
INSERT INTO iam_db.user_roles (user_id, role_id, created_by)
VALUES (
    '30000000-0000-4000-8000-000000000007',
    '10000000-0000-4000-8000-000000000003',
    '30000000-0000-4000-8000-000000000001'
);
INSERT INTO iam_db.outbox (id, event_id, event_type, aggregate_type, aggregate_id, payload, routing_key, status)
VALUES (
    '50000000-0000-4000-8000-000000000006',
    'e0000000-0000-4000-8000-000000000006',
    'UserRegistered',
    'User',
    '30000000-0000-4000-8000-000000000007',
    JSON_OBJECT('userId', '30000000-0000-4000-8000-000000000007', 'role', 'PERSON', 'status', 'PENDING_ACTIVATION'),
    'iam.user.registered',
    'PENDING'
);
COMMIT;
SELECT u.email, r.code AS role_code, o.event_type, o.status AS outbox_status
FROM iam_db.users u
JOIN iam_db.user_roles ur ON ur.user_id = u.id
JOIN iam_db.roles r ON r.id = ur.role_id
JOIN iam_db.outbox o ON o.aggregate_id = u.id
WHERE u.id = '30000000-0000-4000-8000-000000000007';

SELECT '== P8 Disparador BR-02 y funcion fn_count_active_sessions' AS prueba;
UPDATE iam_db.users
SET failed_attempts = 5
WHERE id = '30000000-0000-4000-8000-000000000003';
SELECT email, status, failed_attempts, locked_until IS NOT NULL AS bloqueado_automaticamente
FROM iam_db.users
WHERE id = '30000000-0000-4000-8000-000000000003';

SELECT
    '30000000-0000-4000-8000-000000000003' AS user_id,
    iam_db.fn_count_active_sessions('30000000-0000-4000-8000-000000000003') AS sesiones_activas;
