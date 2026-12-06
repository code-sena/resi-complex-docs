-- ============================================================================
-- V3__security_roles.sql
-- Servicio: 03-units-service (alcance conjunto con 04-people-service)
-- Autora: @AlexandraVargass | Guia 2 (RAP 593107 - Artefacto D3)
-- Proposito: Definir roles de minimo privilegio sin contrasenas reales en el
--            script, conceder permisos por objeto con GRANT y documentar la
--            politica de revocacion explicita con REVOKE.
-- ============================================================================

USE units_db;

-- 1. Creacion de roles de grupo (sin credenciales incrustadas)
CREATE ROLE IF NOT EXISTS 'units_app_role', 'units_readonly_role';

-- 2. Revocacion explicita base para asegurar cero permisos residuales
REVOKE ALL PRIVILEGES, GRANT OPTION FROM 'units_app_role';
REVOKE ALL PRIVILEGES, GRANT OPTION FROM 'units_readonly_role';

-- 3. Rol de la aplicacion: solo DML necesario (SELECT, INSERT, UPDATE) por tabla;
--    usa borrado logico (deleted_at), NO tiene DELETE fisico ni permisos DDL.
GRANT SELECT, INSERT, UPDATE ON units_db.units                     TO 'units_app_role';
GRANT SELECT, INSERT, UPDATE ON units_db.commercial_establishments TO 'units_app_role';
GRANT SELECT, INSERT, UPDATE ON units_db.persons                   TO 'units_app_role';
GRANT SELECT, INSERT, UPDATE ON units_db.person_phones             TO 'units_app_role';
GRANT SELECT, INSERT, UPDATE ON units_db.unit_occupancies          TO 'units_app_role';
GRANT SELECT, INSERT, UPDATE ON units_db.outbox                    TO 'units_app_role';
GRANT SELECT                 ON units_db.v_active_units_directory  TO 'units_app_role';
GRANT EXECUTE ON FUNCTION units_db.fn_active_occupants_by_unit     TO 'units_app_role';

-- 4. Rol de solo lectura / reportes: UNICAMENTE la vista sin datos personales (Ley 1581).
GRANT SELECT ON units_db.v_active_units_directory TO 'units_readonly_role';

-- 5. Cuenta local sin contrasena exclusiva para verificacion de SET ROLE por socket local
--    (las cuentas reales de red se aprovisionan por variables de entorno fuera de Git).
CREATE USER IF NOT EXISTS 'units_verifier'@'localhost';
REVOKE ALL PRIVILEGES, GRANT OPTION FROM 'units_verifier'@'localhost';
GRANT 'units_app_role', 'units_readonly_role' TO 'units_verifier'@'localhost';
SET DEFAULT ROLE 'units_app_role' TO 'units_verifier'@'localhost';

FLUSH PRIVILEGES;
