# ENTREGA-G2 · Guía 2: Planeación de la construcción y base de datos

## 1. Datos de la entrega

| Campo | Valor |
|---|---|
| Ficha | 3239188 |
| Repositorio del equipo | `code-sena/resi-complex-docs` |
| Servicio propio (número y nombre de la carpeta) | `03-units-service` *(alcance conjunto con `04-people-service` acordado en G1)* |
| Usuario de GitHub del autor (el mismo de los commits) | `AlexandraVargass` |
| Rama de entrega | `g2/units-service-AlexandraVargass` |
| Rama de integración destino | `dev` |
| Enlace a la solicitud de cambio (pull request) | Pendiente vincular número al abrir PR desde `g2/units-service-AlexandraVargass` hacia `dev` |
| Motor de base de datos y versión | MySQL 8.0 (`mysql:8.0`, `InnoDB`, `utf8mb4_unicode_ci`) |

## 2. Tabla de propiedad

| Producto | Archivo o carpeta | Tablas u objetos que cubre | Usuario de GitHub del autor | Observación |
|---|---|---|---|---|
| P1 | `construction-plan.md` | 10 elementos de diseño (E-01 a E-10), 12 tareas (T-01 a T-12), ruta crítica, stack, entorno local y versionamiento | `AlexandraVargass` | Cubre el 100 % del modelo de G1 (`units`, `commercial_establishments`, `persons`, `person_phones`, `unit_occupancies`, `outbox`) |
| P1 | `coding-standard.md` | Reglas de nombrado Java 25/Spring Boot + SQL MySQL 8.0, indentación, longitud de línea y documentación Javadoc/SQL | `AlexandraVargass` | Aplicado al 100 % en `V1__` a `V4__` y `pruebas.sql` |
| P1 | `docker-compose.yml`, `.env.example`, `.gitignore` | Servicio `units-service-db` (`mysql:8.0`), `healthcheck`, volumen `units-service-datos` y montajes `:ro` | `AlexandraVargass` | Puerto local por defecto `3313`; `.env` excluido del repositorio |
| P2 | `db/migrations/V1__create_schema.sql` | Esquema `units_db` y las 6 tablas (`units`, `commercial_establishments`, `persons`, `person_phones`, `unit_occupancies`, `outbox`) | `AlexandraVargass` | PK `CHAR(36)` con nombre `pk_`, `NOT NULL`, auditoría completa y `deleted_at` |
| P2 | `db/migrations/V2__constraints_indexes.sql` | 3 FKs internas con `ON DELETE`, 7 `UNIQUE`, 12 `CHECK`, 8 índices, vista `v_active_units_directory`, función `fn_active_occupants_by_unit` y 2 disparadores `BEFORE UPDATE` | `AlexandraVargass` | Cero FKs hacia otros microservicios (`unit_id`, `created_by`, `updated_by` lógicos según `ADR-004`) |
| P2 | `db/migrations/V3__security_roles.sql` | Roles `units_app_role` y `units_readonly_role`, `GRANT` por objeto, `REVOKE` explícito y cuenta local sin clave `units_verifier` | `AlexandraVargass` | Sin contraseñas reales en el script; cero permisos DDL ni `DELETE` físico en roles operativos |
| P2 | `db/migrations/V4__seed.sql` | Datos ficticios: 8 `units`, 5 `commercial_establishments`, 6 `persons`, 7 `person_phones`, 6 `unit_occupancies`, 5 `outbox` | `AlexandraVargass` | ≥ 5 filas ficticias en todas las tablas del modelo |
| P2 | `db/tests/pruebas.sql` | 4 pruebas de violación (`CHECK`, `UNIQUE`, `FK`), 3 pruebas de permisos (`SET ROLE`), `ROLLBACK`, `COMMIT`, función y disparador | `AlexandraVargass` | Ejecutado con `mysql --force -t -u units_verifier` |
| P2 | `db/EVIDENCIA.md` | Salida real de terminal de `down -v`, `up -d`, logs V1–V4, tablas, `SHOW CREATE TABLE`, vista, función, triggers, grants y `pruebas.sql` | `AlexandraVargass` | Reproducido desde volumen vacío en contenedor limpio |
| P2 | `data-model.md` (sección «Schema migration») | Estrategia de migraciones versionadas inmutables y reversión | `AlexandraVargass` | Sincronizado con el modelo de datos entregado en G1 |

## 3. Origen del insumo

| Pregunta | Respuesta |
|---|---|
| Ruta del modelo de datos de la guía 1 que usaste como insumo | `09-microservices/services/03-units-service/data-model.md` (rama `g1/03-units-service-AlexandraVargass`, PR `#27`) |
| Otros documentos de diseño usados (contrato de API, `events.md`, README del servicio, `06-data/`) | `09-microservices/services/03-units-service/README.md`, `events.md`, `data-security.md`, `normalization.md`, `07-api/contracts/openapi/units-service.yaml`, `people-service.yaml` y `06-data/modeling-conventions.md` |
| ¿Corregiste el modelo de datos al construir la base? ¿Qué y por qué? | No fue necesario cambiar la estructura lógica de las 6 tablas de G1; solo se añadió la sección «Schema migration» (D8) en `data-model.md` y se materializaron la vista `v_active_units_directory`, la función `fn_active_occupants_by_unit` y los disparadores `BEFORE UPDATE` en `V2`. |
| ¿Algún archivo de esta entrega lo hizo otra persona? | No (todos los archivos de esta entrega son individuales sobre mi alcance asignado). |

## 4. Qué hice y qué decidí

**Producto 1 (RAP 593106), en 3 a 5 líneas:**  
Organicé el plan en 12 tareas trazadas directamente desde los 10 elementos de diseño de `data-model.md`, contratos OpenAPI y `events.md`, priorizando la ruta crítica de base de datos (`T-02 → T-03 → T-04 → T-05 → T-07 → T-08`, 5,5 h) antes de codificar endpoints. Elegí Java 25 + Spring Boot 4.0.8 + MySQL 8.0 con scripts `V1__`–`V4__` compatibles con Flyway por coherencia con `ADR-004` y mis repositorios reales. La regla del estándar que más cuidado exigió fue separar las convenciones de Java (`camelCase` / `PascalCase`) de las de SQL (`snake_case` plural y prefijos `pk_`, `fk_`, `uq_`, `chk_`, `idx_`) sin mezclarlas.

**Producto 2 (RAP 593107), en 3 a 5 líneas:**  
Las reglas críticas se protegen en el motor mediante `uq_commercial_establishments_unit_id` + `fk_commercial_establishments_units` (relación 1:1 estricta de locales comerciales), `chk_commercial_establishments_hours` (`closing_time > opening_time`) y `chk_unit_occupancies_dates` (`end_date >= start_date`), manteniendo `unit_id` sin FK entre servicios (`ADR-004`). `units_app_role` solo posee `SELECT, INSERT, UPDATE` (sin `DELETE` físico ni DDL) y `units_readonly_role` solo puede consultar la vista `v_active_units_directory` sin datos personales. En `pruebas.sql`, `P1`–`P4` demuestran el rechazo de restricciones, `P5` prueba `command denied` con `SET ROLE` y lectura permitida en la vista, y `P6`–`P7` comprueban `ROLLBACK` y `COMMIT`.

## 5. Autoverificación de mínimos

**Producto 1:**
- [x] C1 Interpretación: ≥ 8 elementos del diseño con su origen y su tarea
- [x] C2 Plan: ≥ 10 tareas con ID, insumo, estimación, dependencia y criterio de terminado
- [x] C3 Stack justificado con ≥ 3 condiciones y una alternativa descartada
- [x] C4 `docker-compose.yml` con versión fijada y `healthcheck`, `.env.example` sin secretos, `.env` ignorado, pasos con salida esperada
- [x] C5 Estrategia de ramas, ≥ 4 commits convencionales propios, solicitud de cambio con plantilla
- [x] C6 Estándar de codificación con nombrado (código y base de datos), indentación, documentación y ejemplos

**Producto 2:**
- [x] D1 V1: esquema y ≥ 4 tablas con PK, tipos, `NOT NULL` y auditoría en las tablas principales
- [x] D2 V2: FK con `ON DELETE` (ninguna hacia otro servicio), ≥ 3 `CHECK`, ≥ 2 `UNIQUE`, ≥ 3 índices, ≥ 1 vista, ≥ 1 función o disparador
- [x] D3 V3: ≥ 2 roles con mínimo privilegio, `GRANT` y `REVOKE`, sin contraseñas reales
- [x] D4 V4: ≥ 5 filas por tabla principal, datos ficticios
- [x] D5 Pruebas: ≥ 4 violaciones, ≥ 2 de permisos, transacción con `ROLLBACK` y con `COMMIT`
- [x] D6 El servicio de base se llama `<servicio>-db`, monta `db/migrations` y `db/tests`, y probé `docker compose down -v` y `docker compose up -d`: V1 a V4 corren sin errores
- [x] D7 `EVIDENCIA.md` con la salida real de la terminal
- [x] D8 Sección «Schema migration» de `data-model.md` actualizada

## 6. Historial de commits

| Día | Mensaje del commit (formato `tipo(alcance): descripción`) |
|---|---|
| 2026-11-26 *(insumo G1 del servicio en el repo)* | `docs(g1): registra propiedad de 03-units-service y 04-people-service` |
| 2026-12-06 | `chore(units): configurar docker compose y variables de entorno de units-service-db` |
| 2026-12-06 | `docs(units): definir plan de construccion y estandar de codificacion` |
| 2026-12-06 | `feat(units): implementar migraciones V1 a V4 de esquema, restricciones, roles y seed` |
| 2026-12-06 | `test(units): agregar pruebas SQL y evidencia real de ejecucion desde cero` |
| 2026-12-06 | `docs(units): diligenciar archivo de entrega ENTREGA-G2` |

## 7. Uso de inteligencia artificial (declaración obligatoria)

| Herramienta | Para qué la usé | Qué verifiqué o cambié después |
|---|---|---|
| Antigravity (asistente IA) | Estructurar borradores de `construction-plan.md`, `coding-standard.md`, scripts SQL `V1__` a `V4__` y batería `pruebas.sql` conforme a `Rubricas_G2.md` | Ajusté el puerto local a `3313`, verifiqué cero contraseñas en `V3__security_roles.sql`, ejecuté `docker compose down -v` y `docker compose up -d` en mi contenedor MySQL 8.0 local comprobando 0 errores en V1–V4 y capturé la salida real de terminal en `db/EVIDENCIA.md` |

## 8. Declaración de autoría

Declaro que los archivos listados en la tabla de propiedad son de mi autoría, que los hice sobre el servicio que asumí en la guía 1, que no entregué como propio material del instructor, del marco de trabajo sin diligenciar ni de otros aprendices, que las migraciones se ejecutan desde cero como lo muestra mi evidencia y que puedo explicar cada archivo en la verificación oral.

Usuario de GitHub: `AlexandraVargass`  Fecha: `2026-12-06`
