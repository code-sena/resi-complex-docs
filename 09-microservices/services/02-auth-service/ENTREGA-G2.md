# ENTREGA-G2 · Guía 2: Planeación de la construcción y base de datos

## 1. Datos de la entrega

| Campo | Valor |
|---|---|
| Ficha | 3239188 |
| Repositorio del equipo | `code-sena/resi-complex-docs` |
| Servicio propio (número y nombre de la carpeta) | `02-auth-service` (`iam-service`, base `iam_db`) |
| Usuario de GitHub del autor (el mismo de los commits) | `Trujillo7915` |
| Rama de entrega | `g2/auth-service-Trujillo7915` |
| Rama de integración destino | `dev` |
| Enlace a la solicitud de cambio (pull request) | https://github.com/code-sena/resi-complex-docs/pull/32 (`#32`) |
| Motor de base de datos y versión | MySQL 8.0 (`mysql:8.0`, `InnoDB`, `utf8mb4_unicode_ci`) |

## 2. Tabla de propiedad

| Producto | Archivo o carpeta | Tablas u objetos que cubre | Usuario de GitHub del autor | Observación |
|---|---|---|---|---|
| P1 | `construction-plan.md` | 10 elementos de diseño (`E-01`–`E-10`), 12 tareas (`T-01`–`T-12`), ruta crítica, stack, entorno local y versionamiento | `Trujillo7915` | Cubre el 100 % del modelo de G1 (`users`, `roles`, `permissions`, `user_roles`, `role_permissions`, `refresh_tokens`, `outbox`) |
| P1 | `coding-standard.md` | Reglas de nombrado Java 25/Spring Boot + SQL MySQL 8.0, indentación (4 espacios), límite 100 chars y documentación Javadoc/SQL | `Trujillo7915` | Aplicado al 100 % en `V1__` a `V4__` y `pruebas.sql` |
| P1 | `docker-compose.yml`, `.env.example`, `.gitignore` | Servicio `auth-service-db` (`mysql:8.0`), `healthcheck`, volumen `auth-service-datos` y montajes `:ro` | `Trujillo7915` | Puerto local por defecto `3311`; `.env` excluido del repositorio |
| P2 | `db/migrations/V1__create_schema.sql` | Esquema `iam_db` y las 7 tablas (`users`, `roles`, `permissions`, `user_roles`, `role_permissions`, `refresh_tokens`, `outbox`) | `Trujillo7915` | PK `CHAR(36)` / PK compuesta con prefijo `pk_`, `NOT NULL`, auditoría completa y `deleted_at` |
| P2 | `db/migrations/V2__constraints_indexes.sql` | 6 FKs internas con `ON DELETE`, 6 `UNIQUE`, 10 `CHECK`, 8 índices, 2 vistas (`v_active_user_roles`, `v_role_permission_matrix`), función `fn_count_active_sessions` y 2 disparadores `BEFORE INSERT`/`BEFORE UPDATE` | `Trujillo7915` | Cero FKs hacia otros microservicios (`users.person_id` lógico hacia `04-people-service` según `ADR-004`) |
| P2 | `db/migrations/V3__security_roles.sql` | 3 roles de mínimo privilegio (`iam_app_role`, `iam_outbox_worker_role`, `iam_audit_readonly_role`), `REVOKE` explícito, `GRANT` por objeto y cuenta local de verificación sin clave | `Trujillo7915` | Sin contraseñas reales en el script; cero DDL ni `DELETE` físico en roles operativos |
| P2 | `db/migrations/V4__seed.sql` | Datos ficticios: 6 `users`, 5 `roles`, 8 `permissions`, 6 `user_roles`, 10 `role_permissions`, 6 `refresh_tokens`, 5 `outbox` | `Trujillo7915` | ≥ 5 filas ficticias en todas las tablas del modelo |
| P2 | `db/tests/pruebas.sql` | 4 pruebas de violación (`CHECK`, `UNIQUE`, `FK`), 3 pruebas de permisos (`SET ROLE`), `ROLLBACK`, `COMMIT`, disparador `BR-02` y función | `Trujillo7915` | Ejecutado con `mysql --force -t -u iam_verifier iam_db` |
| P2 | `db/EVIDENCIA.md` | Salida real de terminal de `down -v`, `up -d`, logs `V1`–`V4`, tablas, `SHOW CREATE TABLE`, vistas, función, triggers, grants y `pruebas.sql` | `Trujillo7915` | Reproducido desde volumen vacío en contenedor limpio `mysql:8.0` |
| P2 | `data-model.md` (sección «Schema migration») | Herramienta, ubicación, convención `V<n>__`, inmutabilidad y estrategia de reversión | `Trujillo7915` | Sincronizado con el modelo entregado en G1 (`PR #26`) |

## 3. Origen del insumo

| Pregunta | Respuesta |
|---|---|
| Ruta del modelo de datos de la guía 1 que usaste como insumo | `09-microservices/services/02-auth-service/data-model.md` (rama `g1/02-auth-service-Trujillo7915`, PR `#26`) |
| Otros documentos de diseño usados (contrato de API, `events.md`, README del servicio, `06-data/`) | `09-microservices/services/02-auth-service/README.md`, `events.md`, `data-security.md`, `normalization.md`, `07-api/contracts/openapi/auth-service.yaml` y `06-data/modeling-conventions.md` |
| ¿Corregiste el modelo de datos al construir la base? ¿Qué y por qué? | No fue necesario cambiar la estructura de las 7 tablas normalizadas de G1; únicamente se agregó la sección «Schema migration» (D8) en `data-model.md` y se implementaron en `V2` las vistas (`v_active_user_roles`, `v_role_permission_matrix`), la función `fn_count_active_sessions` y los 2 disparadores de normalización de correo y auto-bloqueo `BR-02`. |
| ¿Algún archivo de esta entrega lo hizo otra persona? | No; el 100 % de los archivos de esta entrega fueron elaborados individualmente para mi servicio asignado `02-auth-service`. |

## 4. Qué hice y qué decidí

**Producto 1 (RAP 593106), en 3 a 5 líneas:**  
Descompuse el diseño de `02-auth-service` en 10 elementos trazables (`E-01` a `E-10`) y 12 tareas secuenciadas (`T-01` a `T-12`), fijando la ruta crítica de base de datos (`T-02 → T-03 → T-04 → T-05 → T-07 → T-08`, `5,5 h`) antes de codificar los controladores. Elegí Java 25 + Spring Boot 4.0.8 + MySQL 8.0 + migraciones SQL `V1__`–`V4__` compatibles con Flyway en coherencia con `ADR-004` y `resi-complex-iam-service`. En `coding-standard.md` separé explícitamente las reglas de Java (`PascalCase`/`camelCase`/Javadoc) de las de MySQL 8 (`snake_case` plural, prefijos `pk_`/`fk_`/`uq_`/`chk_`/`idx_`/comentarios de regla de negocio).

**Producto 2 (RAP 593107), en 3 a 5 líneas:**  
Materialicé las 7 tablas RBAC y de sesiones en `iam_db` asegurando en el motor las reglas `BR-01`–`BR-03` y `ADR-005` mediante 6 FKs internas nombradas, 6 `UNIQUE`, 10 `CHECK` (incluyendo longitud mínima BCrypt ≥ 60 y `expires_at > created_at`), 2 vistas (`v_active_user_roles` con enmascaramiento de correo sin `password_hash`), la función `fn_count_active_sessions` y el disparador `trg_users_auto_lock_before_update` que bloquea la cuenta al quinto intento fallido. Definí 3 roles de mínimo privilegio sin contraseñas en el script (`iam_app_role` sin `DELETE` físico ni DDL, `iam_outbox_worker_role` aislado a `outbox`, `iam_audit_readonly_role` sin acceso directo a hashes) y validé todo desde volumen vacío en `db/EVIDENCIA.md`.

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
- [x] D6 El servicio de base se llama `<servicio>-db` (`auth-service-db`), monta `db/migrations` y `db/tests`, y probé `docker compose down -v` y `docker compose up -d`: V1 a V4 corren sin errores
- [x] D7 `EVIDENCIA.md` con la salida real de la terminal
- [x] D8 Sección «Schema migration» de `data-model.md` actualizada

## 6. Historial de commits

| Día | Mensaje del commit (formato `tipo(alcance): descripción`) |
|---|---|
| 2026-11-26 *(insumo G1 del servicio en el repo)* | `docs(g1): registra propiedad del servicio 02-auth-service` |
| 2026-12-06 | `chore(auth): configurar docker compose y entorno local de auth-service-db` |
| 2026-12-06 | `docs(auth): definir plan de construccion y estandar de codificacion` |
| 2026-12-06 | `feat(auth): implementar migraciones V1 a V4 de iam_db` |
| 2026-12-06 | `test(auth): agregar pruebas SQL y evidencia real de ejecucion desde cero` |
| 2026-12-06 | `docs(auth): actualizar estrategia de migracion y archivo ENTREGA-G2` |

## 7. Uso de inteligencia artificial (declaración obligatoria)

| Herramienta | Para qué la usé | Qué verifiqué o cambié después |
|---|---|---|
| Antigravity (asistente IA) | Redactar borradores de `construction-plan.md`, `coding-standard.md`, scripts `V1__`–`V4__` y `pruebas.sql` alineados con `Rubricas_G2.md` | Verifiqué la correspondencia 1:1 con mis 7 tablas de `02-auth-service`, asigné el puerto `3311`, aseguré cero contraseñas en `V3__security_roles.sql`, ejecuté `docker compose down -v` y `docker compose up -d` en `mysql:8.0` comprobando 0 errores en `V1`–`V4` y pegué la salida real de terminal en `db/EVIDENCIA.md` |

## 8. Declaración de autoría

Declaro que los archivos listados en la tabla de propiedad son de mi autoría, que los hice sobre el servicio que asumí en la guía 1 (`02-auth-service`), que no entregué como propio material del instructor, del marco de trabajo sin diligenciar ni de otros aprendices, que las migraciones se ejecutan desde cero como lo muestra mi evidencia y que puedo explicar cada archivo en la verificación oral.

Usuario de GitHub: `Trujillo7915` · Fecha: `2026-12-06`
