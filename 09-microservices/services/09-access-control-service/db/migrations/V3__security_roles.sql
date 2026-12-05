-- V3__security_roles.sql
-- Servicio: 09-access-control-service (resi-complex)
-- Responsable: @julianlp-hub
-- Define roles de minimo privilegio sin contrasenas en el script.
-- Las cuentas con inicio de sesion se crean por ambiente usando gestores de secretos.

USE access_control_db;

-- Roles de grupo (sin inicio de sesion ni contrasena)
CREATE ROLE IF NOT EXISTS 'access_control_app', 'access_control_readonly';

-- ============================================================================
-- 1. Rol access_control_app (API Spring Boot): solo DML, sin DDL ni DELETE fisico
-- ============================================================================

GRANT SELECT, INSERT, UPDATE ON access_control_db.visits TO 'access_control_app';
GRANT SELECT, INSERT, UPDATE ON access_control_db.visitor_vehicles TO 'access_control_app';
GRANT SELECT, INSERT, UPDATE ON access_control_db.visitor_preauthorizations TO 'access_control_app';
GRANT SELECT ON access_control_db.access_zones TO 'access_control_app';
GRANT SELECT, INSERT, UPDATE, DELETE ON access_control_db.visit_access_zones TO 'access_control_app';
GRANT SELECT, INSERT, UPDATE ON access_control_db.correspondence TO 'access_control_app';
GRANT SELECT ON access_control_db.v_active_visits TO 'access_control_app';
GRANT SELECT ON access_control_db.v_pending_correspondence TO 'access_control_app';

-- Politica explicita: el rol de la aplicacion nunca debe borrar fisicamente tablas principales ni ejecutar DDL.
REVOKE IF EXISTS DELETE ON access_control_db.visits FROM 'access_control_app';
REVOKE IF EXISTS DELETE ON access_control_db.correspondence FROM 'access_control_app';
REVOKE IF EXISTS CREATE, ALTER, DROP ON access_control_db.* FROM 'access_control_app';

-- ============================================================================
-- 2. Rol access_control_readonly (reportes/tablero): solo vistas y catalogo de zonas
-- ============================================================================

GRANT SELECT ON access_control_db.v_active_visits TO 'access_control_readonly';
GRANT SELECT ON access_control_db.v_pending_correspondence TO 'access_control_readonly';
GRANT SELECT ON access_control_db.access_zones TO 'access_control_readonly';

-- Politica explicita: sin acceso directo a tablas con datos personales ni escritura.
REVOKE IF EXISTS SELECT, INSERT, UPDATE, DELETE ON access_control_db.visits FROM 'access_control_readonly';
REVOKE IF EXISTS SELECT, INSERT, UPDATE, DELETE ON access_control_db.correspondence FROM 'access_control_readonly';

FLUSH PRIVILEGES;
