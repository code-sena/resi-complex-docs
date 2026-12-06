# Plan de construcción — `03-units-service` (alcance conjunto con `04-people-service`)

> **Responsable:** `@AlexandraVargass` · **Guía 2 (RAP 593106 — Artefactos C1, C2, C3, C4 y C5)**  
> **Rama:** `g2/units-service-AlexandraVargass` · **Destino:** `dev`  
> **Motor:** MySQL 8.0 (`units_db`) · **Contenedor:** `units-service-db`

---

## 1. Interpretación del informe de diseño (C1)

Se interpretan **10 elementos del diseño** provenientes de los artefactos de arquitectura y de la Guía 1 (`data-model.md`, `data-security.md`, contratos OpenAPI, `events.md` y `README.md`), cubriendo el **100 % de las 6 tablas** del modelo (`units`, `commercial_establishments`, `persons`, `person_phones`, `unit_occupancies`, `outbox`):

| # | Elemento del diseño | Documento de origen | Qué implica para la construcción | Tarea(s) |
|---|---|---|---|---|
| **E-01** | Tabla `units` con nomenclatura única (`unit_number`), tipo (`RESIDENTIAL`/`COMMERCIAL`) y baja lógica condicionada a deuda cero (`BR-05`) | `data-model.md`, `README.md` (`FR02`, `FR03`) | Crear tabla `units` con PK `CHAR(36)`, `uq_units_unit_number`, `chk_units_unit_type`, `chk_units_status`, auditoría y `deleted_at` | T-03, T-04, T-10 |
| **E-02** | Tabla `commercial_establishments` en relación `1:1` estricta con unidades comerciales y validación de horario (`BR-04`) | `data-model.md`, `units-service.yaml` (`FR04`) | Crear tabla con `uq_commercial_establishments_unit_id`, `fk_commercial_establishments_units` (`ON DELETE RESTRICT`) y `chk_commercial_establishments_hours` | T-03, T-04, T-10 |
| **E-03** | Tabla `persons` con documento y correo únicos y clasificación única de residente/comerciante (`BR-06`, Ley 1581) | `data-model.md`, `people-service.yaml` (`FR21`) | Crear tabla `persons` con `uq_persons_document_number`, `uq_persons_email`, `chk_persons_document_type`, `chk_persons_person_type` y `chk_persons_status` | T-03, T-04, T-11 |
| **E-04** | Tabla `person_phones` que resuelve el atributo multivaluado de teléfonos en `1FN` | `data-model.md`, `normalization.md` (`HU-PPL-001`) | Crear tabla con `fk_person_phones_persons` (`ON DELETE CASCADE`), `uq_person_phones_person_number` y `chk_person_phones_type` | T-03, T-04, T-11 |
| **E-05** | Tabla `unit_occupancies` para historial de propiedad/arriendo y vigencia de permisos `:own` (`BR-07`) | `data-model.md`, `people-service.yaml` (`HU-PPL-002`) | Crear tabla con `fk_unit_occupancies_persons` (`ON DELETE RESTRICT`), `chk_unit_occupancies_dates` (`end_date >= start_date`) e índices compuestos `(unit_id, status)` y `(person_id, status)` | T-03, T-04, T-11 |
| **E-06** | Referencias externas `unit_occupancies.unit_id` y `created_by`/`updated_by` entre microservicios (`ADR-004`, `R9`) | `09-microservices/service-catalog.md`, `data-model.md` | Almacenar `CHAR(36)` **sin `FOREIGN KEY` SQL** hacia otros servicios e indexar `unit_id` para consultas de autorización `:own` | T-03, T-04 |
| **E-07** | Tabla `outbox` para publicación transaccional confiable de eventos de dominio (`ADR-005`) | `data-model.md`, `events.md` | Crear tabla `outbox` con `uq_outbox_event_id`, `chk_outbox_status`, `chk_outbox_retry_count` e índice `idx_outbox_status_created_at` | T-03, T-04, T-12 |
| **E-08** | Consulta frecuente `GET /api/v1/units?type=&status=` y directorio de unidades sin exponer datos personales (PII) | `units-service.yaml`, `data-security.md` | Crear índice `idx_units_type_status` y vista `v_active_units_directory` (une unidades activas, perfil comercial y conteo de ocupantes activos sin cédulas ni teléfonos) | T-04, T-09 |
| **E-09** | Trazabilidad automática en modificaciones (`PATCH / PUT`) y cálculo de ocupación activa | `data-model.md`, `units-service.yaml` | Crear disparadores `BEFORE UPDATE` (`trg_units_before_update`, `trg_persons_before_update`) y función `fn_active_occupants_by_unit` | T-04 |
| **E-10** | Políticas de mínimo privilegio y protección Ley 1581: separación entre rol de aplicación y rol de solo lectura | `data-security.md` (D4, D5) | Crear `units_app_role` (solo DML sin `DELETE` físico ni DDL) y `units_readonly_role` (solo `SELECT` sobre `v_active_units_directory`), con `REVOKE` explícito | T-05, T-07 |

---

## 2. Plan de trabajo estimado y ruta crítica (C2)

| ID | Descripción de la tarea | Insumo de diseño | Estimación (h) | Depende de | Criterio de terminado verificable |
|---|---|---|---|---|---|
| **T-01** | Configurar `docker-compose.yml`, `.env.example` y `.gitignore` para `units-service-db` (MySQL 8.0) | `06-data/modeling-conventions.md`, `10-devops/local-setup.md` | 0,5 | — | `docker compose up -d` inicia `units-service-db` y `docker compose ps` reporta estado `healthy` |
| **T-02** | Redactar `coding-standard.md` para Java 25 / Spring Boot y SQL MySQL 8.0 | `06-data/modeling-conventions.md` | 1,0 | — | Documento con todas las reglas de nombrado, formato y documentación con ejemplo correcto e incorrecto |
| **T-03** | Construir `V1__create_schema.sql`: esquema `units_db` y las 6 tablas con PK nombrada, `NOT NULL` y auditoría | E-01 a E-07 (`data-model.md`) | 1,0 | T-01, T-02 | `V1` se ejecuta sin errores en volumen limpio y `SHOW FULL TABLES` lista las 6 tablas base |
| **T-04** | Construir `V2__constraints_indexes.sql`: 3 FKs internas, 6 `UNIQUE`, 9 `CHECK`, 8 índices, vista `v_active_units_directory`, función y 2 disparadores | E-01 a E-09 | 1,5 | T-03 | `V1` y `V2` corren sin errores; `SHOW CREATE TABLE`, `SHOW FULL TABLES` y `SHOW TRIGGERS` evidencian todos los objetos |
| **T-05** | Construir `V3__security_roles.sql`: roles `units_app_role` y `units_readonly_role`, `GRANT` por objeto y `REVOKE` explícito | E-10 (`data-security.md`) | 0,5 | T-04 | `SHOW GRANTS` confirma permisos mínimos por objeto, cero DDL en roles operativos y cero contraseñas en el script |
| **T-06** | Construir `V4__seed.sql`: carga de datos ficticios (≥ 5 filas por cada tabla principal y registros en hijas) | E-01 a E-07 | 0,5 | T-04 | `V4` inserta ≥ 5 filas en `units`, `commercial_establishments`, `persons`, `person_phones`, `unit_occupancies` y `outbox` sin violar reglas |
| **T-07** | Construir `db/tests/pruebas.sql`: ≥ 4 violaciones (`CHECK`, `UNIQUE`, `FK`), ≥ 2 pruebas de permisos (`SET ROLE`) y transacciones `ROLLBACK` y `COMMIT` | E-01 a E-10 | 1,0 | T-05, T-06 | Ejecución produce los `ERROR` esperados con nombre de restricción, `command denied` en tabla base, lectura exitosa en vista y `ROLLBACK`/`COMMIT` verificados |
| **T-08** | Reproducir desde cero (`docker compose down -v` + `up -d`), capturar salida real en `db/EVIDENCIA.md`, actualizar «Schema migration» en `data-model.md` y llenar `ENTREGA-G2.md` | T-07 | 0,5 | T-07 | `EVIDENCIA.md` contiene la salida real completa de la terminal sin errores en V1–V4 y `ENTREGA-G2.md` está diligenciado |
| **T-09** | Implementar consultas `GET /api/v1/units` y `GET /api/v1/units/{id}` en Spring Boot | E-01, E-08 (`units-service.yaml`) | 2,5 | T-04 | Endpoints paginados y filtrados con pruebas WebMvc/DataJpa en verde |
| **T-10** | Implementar comandos `POST/PUT/DELETE /api/v1/units` y perfil comercial `1:1` con validación REST de deuda (`BR-04`, `BR-05`) | E-01, E-02 (`units-service.yaml`) | 3,5 | T-09 | Cobertura ≥ 80 % verificando creación `1:1` y rechazo HTTP 409 ante deuda |
| **T-11** | Implementar endpoints de `persons`, `person_phones` y cierre de `unit_occupancies` (`HU-PPL-001`, `HU-PPL-002`) | E-03, E-04, E-05 (`people-service.yaml`) | 3,5 | T-04 | Pruebas automatizadas validando unicidad de documento y desactivación `:own` |
| **T-12** | Implementar worker publicador de `outbox` hacia RabbitMQ (`resicomplex.events`) | E-07 (`events.md`) | 2,5 | T-10, T-11 | Eventos `UnitRegistered`, `PersonRegistered` y `OccupancyDeactivated` publicados con `status = 'PUBLISHED'` |

- **Ruta crítica del alcance de Guía 2 (base de datos y planeación):**  
  `T-02 (1,0 h) → T-03 (1,0 h) → T-04 (1,5 h) → T-05 (0,5 h) → T-07 (1,0 h) → T-08 (0,5 h)` = **5,5 horas** de duración mínima (`T-01` de 0,5 h corre en paralelo con `T-02`, y `T-06` de 0,5 h corre en paralelo con `T-05`).
- Las tareas `T-09` a `T-12` corresponden a la codificación de la capa de aplicación planificada para las siguientes actividades de ejecución.

---

## 3. Selección y justificación del stack tecnológico (C3)

| Componente | Selección | Condiciones concretas del servicio o del equipo que la justifican | Alternativa descartada y razón |
|---|---|---|---|
| **Lenguaje y marco de trabajo** | **Java 25 + Spring Boot 4.0.8** (Spring WebMvc, Spring Data JPA, Jakarta Validation, SpringDoc OpenAPI) | (1) Estándar oficial de los 10 servicios de `resi-complex`, ya implementado y probado por la autora en `resi-complex-units-service` y `resi-complex-people-service`; (2) tipado estático fuerte (`record` DTOs + Bean Validation) ideal para invariantes de dominio (`BR-04`–`BR-07`); (3) integración directa con Hibernate `ddl-auto=validate` y Flyway. | **Python + FastAPI:** obligaría a mantener un stack heterogéneo frente a los otros 9 microservicios Java del equipo, duplicando configuración de CI, seguridad y librerías cliente. |
| **Motor de base de datos** | **MySQL 8.0** (`mysql:8.0`, `InnoDB`, `utf8mb4_unicode_ci`) | (1) Definido en `ADR-004` y `06-data/modeling-conventions.md` para todo el proyecto; (2) soporte nativo de transacciones ACID para confirmar cambios de dominio junto con `outbox`; (3) soporte completo en 8.0 de restricciones `CHECK` reales, roles SQL (`CREATE ROLE` / `SET ROLE`), vistas, funciones y disparadores. | **MongoDB 7:** descartado porque la relación `1:1` de locales comerciales, la unicidad de documentos/números de unidad y la vigencia de ocupaciones requieren integridad relacional declarativa y `CHECK` estrictos en el motor. |
| **Herramienta de migraciones** | **Scripts SQL versionados `V1__` a `V4__`** montados en Docker y 100 % compatibles con **Flyway** (`flyway-mysql`) | (1) Permiten levantar y verificar toda la base de datos desde cero con `docker compose down -v && docker compose up -d` sin depender de compilar la API; (2) usan la misma nomenclatura `V<n>__<descripcion>.sql` que consume Flyway en Spring Boot; (3) garantizan historial determinista e inmutable en control de versiones. | **`spring.jpa.hibernate.ddl-auto=update`:** descartado porque modifica tablas automáticamente sin revisión, no genera scripts auditables ni soporta roles DCL, vistas o datos semilla controlados. |

---

## 4. Entorno local: instalación y verificación paso a paso (C4)

Todos los archivos residen en `09-microservices/services/03-units-service/`:
- `docker-compose.yml`: define el servicio `units-service-db` con imagen fijada `mysql:8.0` (sin usar `latest`), `healthcheck` con `mysqladmin ping`, volumen persistente `units-service-datos`, `./db/migrations` montado en `/docker-entrypoint-initdb.d:ro` y `./db/tests` montado en `/tests:ro`.
- `.env.example`: plantilla documentada sin contraseñas reales (puerto local por defecto `3313` para no colisionar con otras instancias locales).
- `.gitignore`: excluye `.env` y `.env.*` para impedir filtración de secretos.

| Paso | Comando (ejecutado en `09-microservices/services/03-units-service/`) | Salida esperada |
|---|---|---|
| **1** | `docker --version` | `Docker version 24.x` (o superior, ej. `29.8.0`) |
| **2** | `cp .env.example .env` *(en PowerShell: `Copy-Item .env.example .env`)* | Crea el archivo local `.env` sin mostrar errores (ignorado por Git) |
| **3** | `docker compose down -v` | Detiene contenedor previo y elimina el volumen `units-service-datos` para iniciar limpio |
| **4** | `docker compose up -d` | `Network ... Created`, `Volume ... Created`, `Container units-service-db Started` |
| **5** | `docker compose ps` | `units-service-db` con estado `Up ... (healthy)` escuchando en `0.0.0.0:3313->3306/tcp` |
| **6** | `docker compose logs units-service-db` | Ejecución en orden de `V1__create_schema.sql`, `V2__constraints_indexes.sql`, `V3__security_roles.sql` y `V4__seed.sql` sin `ERROR`, finalizando con `mysqld: ready for connections` |
| **7** | `docker compose exec -T units-service-db sh -c "mysql --force -t -u units_verifier units_db < /tests/pruebas.sql 2>&1"` | Salida completa de `pruebas.sql`: errores controlados en P1–P5 (`chk_`, `uq_`, `fk_` y `command denied`), consulta exitosa de `v_active_units_directory` y transacciones `ROLLBACK` / `COMMIT` verificadas |

---

## 5. Configuración de versionamiento y control de cambios (C5)

### 5.1 Estrategia de ramas
- **`main`:** rama principal estable de entregas consolidadas del proyecto.
- **`dev`:** rama de integración continua del equipo `code-sena/resi-complex-docs`. No se permiten commits directos ni `git push --force`.
- **`g2/units-service-AlexandraVargass`:** rama individual creada desde `dev` exclusivamente para los artefactos de la Guía 2 dentro de `09-microservices/services/03-units-service/`.
- **Promoción de cambios:** cada avance se registra mediante commits atómicos propios y se integra hacia `dev` a través de una **solicitud de cambio (Pull Request)** diligenciando la plantilla oficial del equipo (`.github/pull_request_template.md`).

### 5.2 Convención de mensajes de commit (Conventional Commits)
Formato obligatorio: `<tipo>(<alcance>): <descripción en minúscula, imperativo y sin punto final>`.
- Tipos usados en esta rama:
  - `chore(units): configurar docker compose y variables de entorno de units-service-db`
  - `docs(units): definir plan de construccion y estandar de codificacion`
  - `feat(units): implementar migraciones V1 a V4 de esquema, restricciones, roles y seed`
  - `test(units): agregar pruebas SQL y evidencia real de ejecucion desde cero`
  - `docs(units): diligenciar archivo de entrega ENTREGA-G2`
