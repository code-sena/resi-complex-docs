# ENTREGA-G2 · Guía 2: Planeación de la construcción y base de datos

## 1. Datos de la entrega

| Campo | Valor |
|---|---|
| Ficha | 3239188 |
| Repositorio del equipo | `code-sena/resi-complex-docs` |
| Servicio propio (número y nombre de la carpeta) | `09-access-control-service` |
| Usuario de GitHub del autor (el mismo de los commits) | `@julianlp-hub` |
| Rama de entrega | `g2/access-control-service-julianlp-hub` |
| Rama de integración destino | `dev` |
| Enlace a la solicitud de cambio (pull request) | https://github.com/code-sena/resi-complex-docs/pull/30 |
| Motor de base de datos y versión | MySQL 8.0 (`mysql:8.0.40`, motor oficial del equipo en `ADR-004` y `06-data/modeling-conventions.md`) |

## 2. Tabla de propiedad

| Producto | Archivo o carpeta | Tablas u objetos que cubre | Usuario de GitHub del autor | Observación |
|---|---|---|---|---|
| P1 | `construction-plan.md` | Interpretación (E-01 a E-10), plan (T-01 a T-11), stack, entorno y versionamiento | `@julianlp-hub` | Cubre las 6 tablas de `09-access-control-service` |
| P1 | `coding-standard.md` | Estándar Java 25/Spring Boot + MySQL 8.0 con ejemplos | `@julianlp-hub` | Aplicado en `V1`–`V4` y `pruebas.sql` |
| P1 | `docker-compose.yml`, `.env.example`, `.gitignore` | Servicio `access-control-db` (`mysql:8.0.40`) con `healthcheck` y volumen | `@julianlp-hub` | Sin secretos reales; `.env` excluido |
| P2 | `db/migrations/V1__create_schema.sql` | `access_zones`, `visitor_preauthorizations`, `visits`, `visitor_vehicles`, `visit_access_zones`, `correspondence` | `@julianlp-hub` | 6 tablas con PK nombradas y auditoría |
| P2 | `db/migrations/V2__constraints_indexes.sql` | 4 FK internas, 2 `UNIQUE`, 10 `CHECK`, 7 índices, 2 vistas (`v_active_visits`, `v_pending_correspondence`), 1 trigger (`trg_visits_before_update`) | `@julianlp-hub` | Cero FK hacia otros microservicios |
| P2 | `db/migrations/V3__security_roles.sql` | Roles `access_control_app` y `access_control_readonly` con `GRANT` y `REVOKE` | `@julianlp-hub` | Sin contraseñas en el script |
| P2 | `db/migrations/V4__seed.sql` | ≥ 5 filas ficticias en cada tabla principal y 6 filas en `visit_access_zones` | `@julianlp-hub` | Datos 100 % ficticios |
| P2 | `db/tests/pruebas.sql` | 5 pruebas de violación, `SHOW GRANTS`, `ROLLBACK`, `COMMIT` y prueba de trigger | `@julianlp-hub` | Salida real capturada en `EVIDENCIA.md` |
| P2 | `db/EVIDENCIA.md` | Logs de `V1`–`V4` desde cero, estructura, pruebas y prueba en vivo de permisos negados/permitidos | `@julianlp-hub` | Ejecutado en Docker MySQL 8.0.40 |
| P2 | `data-model.md` (sección «Schema migration») | Estrategia de migraciones versionadas y reversión | `@julianlp-hub` | Coherente con Flyway y Docker |

## 3. Origen del insumo

| Pregunta | Respuesta |
|---|---|
| Ruta del modelo de datos de la guía 1 que usaste como insumo | `09-microservices/services/09-access-control-service/data-model.md` (y su versión normalizada de PR #29) |
| Otros documentos de diseño usados (contrato de API, `events.md`, README del servicio, `06-data/`) | `09-microservices/services/09-access-control-service/README.md`, `events.md`, `07-api/contracts/openapi/access-control-service.yaml`, `06-data/modeling-conventions.md`, `09-microservices/service-catalog.md` |
| ¿Corregiste el modelo de datos al construir la base? ¿Qué y por qué? | Sí: al probar el trigger `trg_visits_before_update` en Docker se verificó que las fechas de entrada en `V4__seed.sql` debían ser anteriores a `CURRENT_TIMESTAMP` para respetar `chk_visits_exit_at`, y se añadió la vista `v_pending_correspondence` para que `access_control_readonly` consulte paquetes pendientes sin exponer `pickup_pin_hash`. |
| ¿Algún archivo de esta entrega lo hizo otra persona? | No. Todos los archivos listados en la tabla de propiedad fueron elaborados y probados individualmente por `@julianlp-hub`. |

## 4. Qué hice y qué decidí

**Producto 1 (RAP 593106):**  
Organicé el plan en 11 tareas ordenadas por dependencias (ruta crítica `T-01 → T-03 → T-04 → T-05 → T-07 → T-08`), eligiendo Java 25 + Spring Boot 4.0.8 + MySQL 8.0 + migraciones SQL compatibles con Flyway para mantener homogeneidad con el resto del equipo `resi-complex` (`ADR-004`). La regla más delicada del estándar fue separar las convenciones de Java (`camelCase` en métodos/atributos) de las de MySQL (`snake_case` en tablas, columnas y restricciones con prefijo `pk_`, `fk_`, `uq_`, `chk_`, `idx_`).

**Producto 2 (RAP 593107):**  
Las reglas críticas de portería (`BR-13` y `FR14`) quedan protegidas por `chk_visits_visitor_type`, `chk_visits_exit_at` y el trigger `trg_visits_before_update`, mientras que `uq_visitor_vehicles_visit_id` garantiza la relación 1:1 opcional entre visita y vehículo. En seguridad, `access_control_app` solo tiene DML sin DDL ni `DELETE` físico sobre tablas principales, y `access_control_readonly` solo puede hacer `SELECT` sobre las vistas (`v_active_visits` con documento enmascarado y `v_pending_correspondence` sin `pickup_pin_hash`), demostrado con `ERROR 1142` al intentar leer `visits` o insertar en `access_zones`.

## 5. Autoverificación de mínimos

**Producto 1:**
- [x] C1 Interpretación: ≥ 8 elementos del diseño con su origen y su tarea (10 elementos)
- [x] C2 Plan: ≥ 10 tareas con ID, insumo, estimación, dependencia y criterio de terminado (11 tareas + ruta crítica)
- [x] C3 Stack justificado con ≥ 3 condiciones y una alternativa descartada
- [x] C4 `docker-compose.yml` con versión fijada (`mysql:8.0.40`) y `healthcheck`, `.env.example` sin secretos, `.env` ignorado, pasos con salida esperada
- [x] C5 Estrategia de ramas, ≥ 4 commits convencionales propios, solicitud de cambio con plantilla (#30)
- [x] C6 Estándar de codificación con nombrado (código y base de datos), indentación, documentación y ejemplos

**Producto 2:**
- [x] D1 V1: esquema y ≥ 4 tablas con PK, tipos, `NOT NULL` y auditoría en las tablas principales (6 tablas)
- [x] D2 V2: FK con `ON DELETE` (ninguna hacia otro servicio), ≥ 3 `CHECK` (10), ≥ 2 `UNIQUE` (2), ≥ 3 índices (7), ≥ 1 vista (2), ≥ 1 disparador (`trg_visits_before_update`)
- [x] D3 V3: ≥ 2 roles con mínimo privilegio, `GRANT` y `REVOKE`, sin contraseñas reales
- [x] D4 V4: ≥ 5 filas por tabla principal, datos ficticios
- [x] D5 Pruebas: ≥ 4 violaciones (5), ≥ 2 de permisos (negadas y permitida), transacción con `ROLLBACK` y con `COMMIT`
- [x] D6 El servicio de base se llama `access-control-db`, monta `db/migrations` y `db/tests`, y probé `docker compose down -v` y `docker compose up -d`: V1 a V4 corren sin errores
- [x] D7 `EVIDENCIA.md` con la salida real de la terminal
- [x] D8 Sección «Schema migration» de `data-model.md` actualizada

## 6. Historial de commits

| Día | Mensaje del commit (formato `tipo(alcance): descripción`) |
|---|---|
| 2026-12-05 | `chore(access-control): configurar docker compose y variables de entorno` y `docs(access-control): definir plan de construccion y estandar de codificacion` |
| 2026-12-06 | `feat(access-control): crear migraciones V1 a V4 de access_control_db` y `test(access-control): agregar pruebas SQL, evidencia real y ENTREGA-G2` |

## 7. Uso de inteligencia artificial (declaración obligatoria)

| Herramienta | Para qué la usé | Qué verifiqué o cambié después |
|---|---|---|
| Antigravity (Gemini) | Apoyo para estructurar los scripts `V1`–`V4` en sintaxis MySQL 8.0, redactar `pruebas.sql` y verificar cada criterio de `Rubricas_G2.md`. | Ejecuté personalmente `docker compose down -v` y `up -d` en mi equipo, detecté y corregí el conflicto de fechas de `V4__seed.sql` frente a `chk_visits_exit_at` al probar el trigger `trg_visits_before_update`, y validé los permisos negados/permitidos con `ERROR 1142` para poder explicar cada script en la verificación oral. |

## 8. Declaración de autoría

Declaro que los archivos listados en la tabla de propiedad son de mi autoría, que los hice sobre el servicio que asumí en la guía 1, que no entregué como propio material del instructor, del marco de trabajo sin diligenciar ni de otros aprendices, que las migraciones se ejecutan desde cero como lo muestra mi evidencia y que puedo explicar cada archivo en la verificación oral.

Usuario de GitHub: `@julianlp-hub`  Fecha: `2026-12-06`
