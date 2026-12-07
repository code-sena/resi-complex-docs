-- V3__security_roles.sql
-- Servicio: 02-auth-service (iam-service) · Motor: MySQL 8.0
-- Define 3 roles de grupo con minimo privilegio (sin contrasenas reales en el script).
-- Las credenciales de cuentas operativas con login se inyectan por secretos de ambiente.

USE iam_db;

-- 1. Creacion de roles de grupo (sin inicio de sesion directo)
CREATE ROLE IF NOT EXISTS
    'iam_app_role',
    'iam_outbox_worker_role',
    'iam_audit_readonly_role';

-- 2. Politica explicita de base limpia (REVOKE previo para garantizar cero permisos residuales)
REVOKE ALL PRIVILEGES, GRANT OPTION
    FROM 'iam_app_role', 'iam_outbox_worker_role', 'iam_audit_readonly_role';

-- Permiso minimo de uso de conexion (equivalente a GRANT USAGE sobre el esquema)
GRANT USAGE ON *.* TO 'iam_app_role', 'iam_outbox_worker_role', 'iam_audit_readonly_role';

-- 3. Permisos por objeto para iam_app_role (microservicio en ejecucion: cero DDL, cero DELETE fisico)
GRANT SELECT, INSERT, UPDATE ON iam_db.users TO 'iam_app_role';
GRANT SELECT ON iam_db.roles TO 'iam_app_role';
GRANT SELECT ON iam_db.permissions TO 'iam_app_role';
GRANT SELECT, INSERT, UPDATE ON iam_db.user_roles TO 'iam_app_role';
GRANT SELECT ON iam_db.role_permissions TO 'iam_app_role';
GRANT SELECT, INSERT, UPDATE ON iam_db.refresh_tokens TO 'iam_app_role';
GRANT SELECT, INSERT ON iam_db.outbox TO 'iam_app_role';
GRANT SELECT ON iam_db.v_active_user_roles TO 'iam_app_role';
GRANT SELECT ON iam_db.v_role_permission_matrix TO 'iam_app_role';
GRANT EXECUTE ON FUNCTION iam_db.fn_count_active_sessions TO 'iam_app_role';

-- 4. Permisos por objeto para iam_outbox_worker_role (aislado exclusivamente en outbox)
GRANT SELECT, UPDATE ON iam_db.outbox TO 'iam_outbox_worker_role';

-- 5. Permisos por objeto para iam_audit_readonly_role (solo lectura segura, sin hashes)
GRANT SELECT ON iam_db.roles TO 'iam_audit_readonly_role';
GRANT SELECT ON iam_db.permissions TO 'iam_audit_readonly_role';
GRANT SELECT ON iam_db.user_roles TO 'iam_audit_readonly_role';
GRANT SELECT ON iam_db.role_permissions TO 'iam_audit_readonly_role';
GRANT SELECT ON iam_db.outbox TO 'iam_audit_readonly_role';
GRANT SELECT ON iam_db.v_active_user_roles TO 'iam_audit_readonly_role';
GRANT SELECT ON iam_db.v_role_permission_matrix TO 'iam_audit_readonly_role';
GRANT EXECUTE ON FUNCTION iam_db.fn_count_active_sessions TO 'iam_audit_readonly_role';

-- 6. Cuenta local de verificacion de pruebas (sin contrasena hardcodeada, solo localhost/socket)
CREATE USER IF NOT EXISTS 'iam_verifier'@'localhost';
GRANT 'iam_app_role', 'iam_outbox_worker_role', 'iam_audit_readonly_role'
    TO 'iam_verifier'@'localhost';
SET DEFAULT ROLE 'iam_app_role' TO 'iam_verifier'@'localhost';

FLUSH PRIVILEGES;
