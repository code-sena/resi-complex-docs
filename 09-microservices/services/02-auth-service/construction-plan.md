# Plan de Construcción — `02-auth-service` (`iam-service`)

> **Responsable:** `@Trujillo7915` · **Ficha:** `3239188` · **Guía 2 (RAP 593106 — Producto 1: C1 a C5)**  
> **Insumo principal:** [`data-model.md`](./data-model.md), [`data-security.md`](./data-security.md), [`README.md`](./README.md), [`events.md`](./events.md) y [`07-api/contracts/openapi/auth-service.yaml`](../../../07-api/contracts/openapi/auth-service.yaml).

---

## 1. Interpretación del diseño (C1)

| # | Elemento del diseño de `02-auth-service` | Documento de origen | Qué implica para la construcción | Tarea(s) |
|---|---|---|---|---|
| **E-01** | Tabla `users` con `email` único, `password_hash` BCrypt (≥ 60 chars), `status` y bloqueo tras 5 intentos fallidos (`BR-02`) | `data-model.md`, `README.md` (`FR01`, `FR20`) | Crear tabla `users` en `V1`, restricciones `uq_users_email`, `chk_users_status`, `chk_users_failed_attempts`, `chk_users_password_hash_len` y disparador de auto-bloqueo `trg_users_auto_lock_before_update` en `V2` | `T-03`, `T-04` |
| **E-02** | Catálogos RBAC `roles` (5 roles canónicos) y `permissions` (`recurso:accion`) | `data-model.md`, `00-governance/security-policy.md` | Crear tablas `roles` y `permissions` en `V1`, `uq_roles_code`, `chk_roles_code`, `uq_permissions_code`, `chk_permissions_action` y vista `v_role_permission_matrix` en `V2` | `T-03`, `T-04`, `T-06` |
| **E-03** | Relaciones N:M `users ↔ roles` y `roles ↔ permissions` | `data-model.md`, `normalization.md` | Crear tablas intermedias `user_roles` y `role_permissions` con PK compuesta y 4 FKs internas (`ON DELETE CASCADE`/`RESTRICT`) e índices inversos | `T-03`, `T-04` |
| **E-04** | Sesiones rotativas de 7 días en `refresh_tokens` con `family_id`, `replaced_by` y detección de reúso (`BR-03`, `ADR-006`) | `data-model.md`, `README.md` | Crear tabla `refresh_tokens`, FKs internas (`user_id`, `replaced_by`), `uq_refresh_tokens_token_hash`, `chk_refresh_tokens_expires`, índice `(family_id, revoked)` y función `fn_count_active_sessions` | `T-03`, `T-04`, `T-07` |
| **E-05** | Referencia externa `users.person_id` perteneciente a `04-people-service` | `data-model.md`, `README.md`, `ADR-004` | Declarar `person_id CHAR(36) NULL` con `uq_users_person_id` e índice `idx_users_person_id`, **sin `FOREIGN KEY` SQL**; validación desacoplada por API REST | `T-03`, `T-04` |
| **E-06** | Tabla `outbox` para publicación transaccional de `UserRegistered` y `UserActivated` en RabbitMQ | `events.md`, `data-model.md`, `ADR-005` | Crear `outbox` en `V1`, `uq_outbox_event_id`, `chk_outbox_status`, `chk_outbox_retry_count` e índice `(status, occurred_at)`; transacción atómica usuario + outbox | `T-03`, `T-04`, `T-07`, `T-12` |
| **E-07** | Segregación de acceso: aplicación sin `DELETE` físico ni DDL, worker aislado en `outbox` y auditoría solo lectura sin hashes | `data-security.md` (D4 y D5) | Definir vista segura `v_active_user_roles` (enmascarando correo y excluyendo `password_hash`) y 3 roles de mínimo privilegio (`iam_app_role`, `iam_outbox_worker_role`, `iam_audit_readonly_role`) en `V3` | `T-04`, `T-05`, `T-07` |
| **E-08** | Contratos REST `POST /register`, `POST /login`, `POST /refresh`, `POST /logout` | `07-api/contracts/openapi/auth-service.yaml` | Implementar casos de uso de autenticación, emisión JWT (1h) y rotación de refresh token (7d) en Java 25 / Spring Boot | `T-09`, `T-10` |
| **E-09** | Contratos administrativos `FR20`: aprovisionamiento de personal, activación y gestión de roles (`GET/POST /users`, `GET /roles`) | `07-api/contracts/openapi/auth-service.yaml`, `README.md` | Implementar endpoints protegidos por rol `ADMINISTRATOR`, activación de cuentas y consulta de matriz de permisos | `T-11` |
| **E-10** | Endpoint `GET /health` y observabilidad del contenedor `iam_db` | `auth-service.yaml`, `runbook.md` | Configurar `healthcheck` real en `docker-compose.yml` (`mysqladmin ping`) y sonda de conectividad en Spring Boot Actuator | `T-01`, `T-09` |

---

## 2. Plan de trabajo (C2)

| ID | Tarea | Insumo de diseño | Estimación (h) | Depende de | Criterio de terminado (DoD) |
|---|---|---|---|---|---|
| **T-01** | Configurar `docker-compose.yml`, `.env.example` y `.gitignore` para `auth-service-db` | `E-10`, `06-data/modeling-conventions.md` | 0,5 | — | `docker compose up -d` levanta `auth-service-db` (`mysql:8.0`) en estado `healthy` sin secretos en Git |
| **T-02** | Definir el estándar de codificación Java 25 / Spring Boot y SQL MySQL 8.0 (`coding-standard.md`) | `_stacks/java-spring.md`, `06-data/modeling-conventions.md` | 1,0 | — | `coding-standard.md` completo con ejemplos correctos e incorrectos para código y BD |
| **T-03** | Construir `V1__create_schema.sql`: esquema `iam_db` y las 7 tablas con PK, tipos, `NOT NULL` y auditoría | `E-01` a `E-06`, `data-model.md` | 1,0 | `T-01`, `T-02` | `V1` se ejecuta sin errores en volumen vacío y crea las 7 tablas exactas |
| **T-04** | Construir `V2__constraints_indexes.sql`: 6 FKs internas, 6 `UNIQUE`, 10 `CHECK`, 8 índices, 2 vistas, 1 función y 2 disparadores | `E-01` a `E-07`, `data-model.md` | 1,5 | `T-03` | `V1` + `V2` corren sin errores; `SHOW CREATE TABLE`, vistas, función y triggers verificados |
| **T-05** | Construir `V3__security_roles.sql`: roles de mínimo privilegio (`iam_app_role`, `iam_outbox_worker_role`, `iam_audit_readonly_role`) con `GRANT` y `REVOKE` | `E-07`, `data-security.md` | 0,5 | `T-04` | `SHOW GRANTS` refleja mínimo privilegio, cero contraseñas en el script y aislamiento de hashes |
| **T-06** | Construir `V4__seed.sql`: datos ficticios para las 7 tablas (`users`, `roles`, `permissions`, `user_roles`, `role_permissions`, `refresh_tokens`, `outbox`) | `E-01` a `E-06` | 0,5 | `T-04` | ≥ 5 filas ficticias en todas las tablas principales y asignaciones válidas sin errores |
| **T-07** | Escribir y ejecutar `db/tests/pruebas.sql`: violaciones (`CHECK`/`UNIQUE`/`FK`), permisos (`SET ROLE`), `ROLLBACK`, `COMMIT`, función y trigger | `E-01`, `E-04`, `E-06`, `E-07` | 1,0 | `T-05`, `T-06` | Todas las pruebas reproducen el `ERROR` o resultado esperado en contenedor limpio |
| **T-08** | Reproducir desde cero (`down -v` + `up -d`), capturar `db/EVIDENCIA.md`, actualizar `Schema migration` y redactar `ENTREGA-G2.md` | `T-01` a `T-07` | 0,5 | `T-07` | Salida real completa en `db/EVIDENCIA.md` y PR abierta hacia `dev` con plantilla diligenciada |
| **T-09** | Configurar proyecto Spring Boot 4.0.8 + Java 25, Flyway (`ddl-auto=validate`) y `GET /health` | `E-08`, `E-10`, `README.md` | 2,0 | `T-04` | Servicio arranca validando el esquema `iam_db` y responde `200 OK` en `/health` |
| **T-10** | Implementar casos de uso de autenticación (`POST /register`, `/login`, `/refresh`, `/logout`) con BCrypt, JWT y rotación por familia | `E-01`, `E-04`, `E-08` | 4,0 | `T-09` | Pruebas unitarias e integración en verde con bloqueo `BR-02` y revocación `BR-03` |
| **T-11** | Implementar administración de usuarios y matriz RBAC (`FR20`: provisión, activación y roles) | `E-02`, `E-03`, `E-09` | 3,0 | `T-10` | Endpoints administrativos validados contra contrato OpenAPI y roles |
| **T-12** | Implementar *Outbox Relay* hacia RabbitMQ (`resicomplex.events`) para `UserRegistered` y `UserActivated` | `E-06`, `events.md` | 2,5 | `T-10` | Eventos publicados con idempotencia y transición `PENDING → PUBLISHED` |

- **Esfuerzo total planeado:** `18,0 horas` (`6,5 horas` en alcance de Guía 2: `T-01` a `T-08`; `11,5 horas` en codificación del servicio: `T-09` a `T-12`).
- **Ruta crítica de la Guía 2:** `T-02 → T-03 → T-04 → T-05 → T-07 → T-08` (`5,5 horas` continuas). Las tareas `T-09` a `T-12` corresponden a la implementación del microservicio sobre la base ya validada.

---

## 3. Selección del stack (C3)

| Decisión | Tecnología elegida | Condiciones concretas del servicio y del equipo que la justifican | Alternativa descartada y razón |
|---|---|---|---|
| **Lenguaje y marco** | **Java 25 + Spring Boot 4.0.8** (`_stacks/java-spring.md`) | (1) Estándar oficial del equipo en todos los microservicios de `resi-complex` (`ADR-002`); (2) **Spring Security** ofrece soporte maduro para BCrypt (costo ≥ 12), filtros JWT y RBAC declarativo; (3) arquitectura hexagonal/MVC limpia y tipado fuerte para reglas de seguridad críticas (`BR-01`–`BR-03`). | **Node.js + Express:** descartado porque exige ensamblar librerías externas heterogéneas para seguridad, transacciones y migraciones, y rompe la homogeneidad operativa del equipo Java. |
| **Motor de base de datos** | **MySQL 8.0** (`mysql:8.0`, `InnoDB`, `utf8mb4_unicode_ci`) | (1) Decisión arquitectónica del proyecto (`ADR-004`) y estándar `06-data/modeling-conventions.md`; (2) transacciones ACID estrictas para rotación de `refresh_tokens` y escritura atómica `users` + `outbox`; (3) soporte nativo de `CHECK` (≥ 8.0.16), roles RBAC de BD (`CREATE ROLE` / `SET ROLE`) y vistas `SQL SECURITY DEFINER`. | **MongoDB (NoSQL documental):** descartado porque el modelo de 7 tablas RBAC posee estructura fija, relaciones N:M normalizadas y restricciones declarativas obligatorias en el motor. |
| **Herramienta de migraciones** | **Scripts SQL versionados `V1__` a `V4__`** ejecutados por Docker (`initdb.d`) y compatibles con **Flyway** | (1) Reproducibles desde cero con un solo comando `docker compose down -v && docker compose up -d` sin depender del código de la aplicación; (2) compatibilidad directa con Flyway y `spring.jpa.hibernate.ddl-auto=validate` en `resi-complex-iam-service`; (3) historial inmutable y auditable en Git. | **Hibernate `ddl-auto=update`:** descartado porque modifica tablas implícitamente sin control de versiones, no crea roles ni vistas de seguridad y es riesgoso en producción. |

---

## 4. Entorno local (C4)

Archivos ubicados en `09-microservices/services/02-auth-service/`:
- `docker-compose.yml`: define el servicio `auth-service-db` con imagen fijada `mysql:8.0`, `healthcheck` (`mysqladmin ping`), volumen nombrado `auth-service-datos` y montajes en solo lectura `./db/migrations:/docker-entrypoint-initdb.d:ro` y `./db/tests:/tests:ro`.
- `.env.example`: plantilla de variables sin contraseñas reales (puerto local por defecto `3311` para evitar colisión con instancias locales en `3306` y con otros microservicios).
- `.gitignore`: excluye `.env` para impedir fuga de secretos locales.

### Pasos verificados de instalación y arranque desde cero

| Paso | Comando (desde `09-microservices/services/02-auth-service/`) | Salida esperada |
|---|---|---|
| 1 | `docker --version` | `Docker version 24` o superior (verificado con `Docker version 29.x`) |
| 2 | `cp .env.example .env` *(PowerShell: `Copy-Item .env.example .env -Force`)* | Sin salida (crea el archivo local ignorado por Git) |
| 3 | `docker compose down -v` | Detiene y elimina contenedor y volumen previo (`Volume ... Removed` o sin recursos previos) |
| 4 | `docker compose up -d` | `Container auth-service-db Started` |
| 5 | `docker compose ps` | Servicio `auth-service-db` en estado `Up ... (healthy)` en puerto `0.0.0.0:3311->3306/tcp` |
| 6 | `docker compose logs auth-service-db` | Líneas `running /docker-entrypoint-initdb.d/V1__create_schema.sql` hasta `V4__seed.sql` sin ningún `ERROR` |
| 7 | `docker compose exec -T auth-service-db sh -c "mysql --force -t -u iam_verifier iam_db < /tests/pruebas.sql 2>&1"` | Ejecuta `P1` a `P8` mostrando los `ERROR` esperados de `CHECK`/`UNIQUE`/`FK`/`command denied`, vista permitida, `ROLLBACK`, `COMMIT`, trigger y función |

---

## 5. Versionamiento (C5)

### Estrategia de ramas

```text
main (estable / releases verificados)
  └── dev (rama de integración del equipo)
        └── g2/auth-service-Trujillo7915 (rama individual de Guía 2)
```

- **Reglas obligatorias:**
  1. Nadie realiza commits directos sobre `main` ni sobre `dev`.
  2. El trabajo de Guía 2 de `02-auth-service` se desarrolla íntegramente en la rama `g2/auth-service-Trujillo7915` creada desde `dev`, tocando únicamente archivos dentro de `09-microservices/services/02-auth-service/`.
  3. Toda integración hacia `dev` ingresa mediante **Pull Request** usando la plantilla oficial del equipo (`.github/pull_request_template.md`) con descripción del cambio, comandos de prueba y lista de verificación.
  4. Está prohibido reescribir historial (`git push --force`) sobre la rama de entrega o modificar ramas de compañeros.

### Convención de commits (Conventional Commits)

Formato estricto: `tipo(alcance): descripción breve en minúscula, en imperativo y sin punto final`.

- **Ejemplos correctos (aplicados en esta entrega):**
  - `chore(auth): configurar docker compose y entorno local de auth-service-db`
  - `docs(auth): definir plan de construccion y estandar de codificacion`
  - `feat(auth): implementar migraciones V1 a V4 de iam_db`
  - `test(auth): agregar pruebas SQL y evidencia real de ejecucion desde cero`
  - `docs(auth): actualizar estrategia de migracion y archivo ENTREGA-G2`
- **Ejemplos incorrectos (evitados):**
  - `cambios finales`, `Update V1.sql`, `subiendo base de datos.`, `fix`
