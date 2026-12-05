# Plan de Construcción — `09-access-control-service`

> **Microservicio:** `09-access-control-service` (`resi-complex-access-control-service`)  
> **Responsable:** `@julianlp-hub`  
> **Guía:** G2 · RAP 593106 (Planeación de la construcción del software)  
> **Motor:** MySQL 8.0 (`access_control_db`)

---

## 1. Interpretación del diseño (C1)

| # | Elemento del diseño | Documento de origen | Qué implica para la construcción | Tarea(s) |
|---|---|---|---|---|
| E-01 | Tabla `visits` con clasificación `PERSONAL` / `COMMERCIAL_CLIENT` (`BR-13`) y validación `exit_at >= entry_at` | `data-model.md`, `README.md` (`FR12`, `FR14`) | Crear tabla con PK `CHAR(36)`, `CHECK` de tipo/estado/fechas, auditoría y borrado lógico | T-03, T-04 |
| E-02 | Tabla `visitor_vehicles` en relación 1:1 opcional con `visits` (`FR13`) | `data-model.md`, `README.md` | Crear tabla con `visit_id UNIQUE` + `FK → visits(id) ON DELETE CASCADE`, `CHECK` de placa y tipo | T-03, T-04 |
| E-03 | Tabla `visitor_preauthorizations` con ciclo `PENDING`/`USED`/`EXPIRED`/`CANCELLED` (`FR22`) | `data-model.md`, `README.md` | Crear tabla con `CHECK` de estado e índice compuesto `(unit_id, valid_date, status)` y FK opcional desde `visits` | T-03, T-04 |
| E-04 | Relación N:M `visits` ↔ `access_zones` resuelta por `visit_access_zones` | `data-model.md`, `normalization.md` | Crear `access_zones` (`zone_code UNIQUE`) y tabla intermedia `visit_access_zones` con PK compuesta `(visit_id, zone_id)` y dos FK internas | T-03, T-04 |
| E-05 | Tabla `correspondence` con PIN de entrega (`pickup_pin_hash`, `BR-14`) y transición `PENDING_PICKUP → DELIVERED` (`FR15`, `FR16`) | `data-model.md`, `README.md` | Crear tabla con hash de PIN (nunca en texto plano), `CHECK` de tipo/estado/fechas e índice `(unit_id, status)` | T-03, T-04 |
| E-06 | Referencias externas `unit_id`, `logged_by`, `authorized_by`, `delivered_to` sin FK SQL (`ADR-004`) | `service-catalog.md`, `data-model.md` | Guardar identificadores `CHAR(36)` **sin `FOREIGN KEY`** hacia otros servicios e indexarlos para consultas rápidas | T-03, T-04 |
| E-07 | Consultas de portería `GET /api/v1/visits/active` y `GET /api/v1/correspondence?unitId=` | `README.md`, `access-control-service.yaml` | Crear vista `v_active_visits` (sin exponer datos sensibles innecesarios) e índices de consulta frecuente | T-04, T-09 |
| E-08 | Control de acceso por rol: la API escribe datos operativos y el rol de auditoría/reportes solo consulta vistas (`SECURITY_GUARD`, `ADMINISTRATOR`, `BOARD`) | `README.md`, `data-security.md` | Crear roles de mínimo privilegio (`access_control_app` solo DML sin DDL; `access_control_readonly` solo `SELECT` sobre vistas) | T-05 |
| E-09 | Actualización de estado al registrar salida (`PATCH /api/v1/visits/{id}/exit`) y entrega (`PATCH /api/v1/correspondence/{id}/deliver`) | `README.md`, `access-control-service.yaml` | Implementar disparador (`TRIGGER`) que valide/actualice marca de tiempo e integridad de estados en `visits` | T-04, T-10 |
| E-10 | Publicación de eventos `VisitRegistered`, `VisitEnded`, `CorrespondenceReceived`, `CorrespondenceDelivered` en RabbitMQ | `events.md` | Planeado para fase de codificación del microservicio Spring Boot (fuera del alcance de scripts BD de G2) | T-11 |

---

## 2. Plan de trabajo estimado (C2)

| ID | Tarea | Insumo de diseño | Estimación (h) | Depende de | Criterio de terminado |
|---|---|---|---|---|---|
| T-01 | Configurar `docker-compose.yml`, `.env.example` y `.gitignore` de `access-control-db` | `06-data/modeling-conventions.md`, `README.md` | 0,5 | — | `docker compose up -d` levanta MySQL 8.0 en estado `healthy` |
| T-02 | Definir estándar de codificación Java/Spring + MySQL 8.0 en `coding-standard.md` | `README.md`, `06-data/modeling-conventions.md` | 1,0 | — | Todas las categorías de nombrado, formato y documentación con ejemplo correcto e incorrecto |
| T-03 | Escribir `V1__create_schema.sql`: esquema y las 6 tablas (`visits`, `visitor_vehicles`, `visitor_preauthorizations`, `access_zones`, `visit_access_zones`, `correspondence`) | E-01 a E-06 | 1,0 | T-01, T-02 | `V1` corre sin errores en contenedor limpio y crea las 6 tablas con PK y auditoría |
| T-04 | Escribir `V2__constraints_indexes.sql`: FK internas, `CHECK`, `UNIQUE`, índices, vista `v_active_visits` y disparador de auditoría/estado | E-01 a E-07, E-09 | 1,5 | T-03 | `V1` y `V2` corren sin errores; todas las restricciones tienen nombre y los índices/vista/trigger existen |
| T-05 | Escribir `V3__security_roles.sql`: roles de mínimo privilegio (`access_control_app`, `access_control_readonly`), `GRANT` por objeto y `REVOKE` explícito | E-08 | 0,5 | T-04 | `SHOW GRANTS` evidencia permisos mínimos sin DDL para la app y solo vista para lectura |
| T-06 | Escribir `V4__seed.sql`: ≥ 5 filas ficticias en cada tabla principal y filas en `visit_access_zones` | E-01 a E-05 | 0,5 | T-04 | Todas las tablas cargan datos ficticios válidos respetando restricciones |
| T-07 | Escribir `db/tests/pruebas.sql`: ≥ 4 pruebas de violación (`CHECK`, `UNIQUE`, `FK`), ≥ 2 pruebas de permisos y transacciones `ROLLBACK` y `COMMIT` | E-01 a E-08 | 1,0 | T-05, T-06 | Cada prueba de error arroja el nombre de restricción o acceso denegado esperado; `ROLLBACK` deja dato intacto |
| T-08 | Ejecutar verificación desde cero (`down -v` + `up -d`), documentar `db/EVIDENCIA.md` y actualizar «Schema migration» en `data-model.md` | T-07 | 0,5 | T-07 | `EVIDENCIA.md` contiene salida real completa de terminal sin errores en V1–V4 |
| T-09 | Implementar endpoints de consulta `GET /api/v1/visits/active` y `GET /api/v1/correspondence` en Spring Boot | E-07, `access-control-service.yaml` | 3,0 | T-04 | Pruebas de integración en verde contra MySQL en contenedor |
| T-10 | Implementar endpoints de comando `POST/PATCH /api/v1/visits` y `POST/PATCH /api/v1/correspondence` con verificación de PIN | E-01, E-05, E-09 | 4,0 | T-09 | Flujos de ingreso/salida y entrega por PIN verificados con pruebas automatizadas |
| T-11 | Integrar publicación de eventos de dominio en RabbitMQ (`access.visit.*`, `access.correspondence.*`) | E-10, `events.md` | 3,0 | T-10 | Eventos publicados y visibles en el exchange local `resicomplex.events` |

**Ruta crítica (alcance G2):** `T-01 → T-03 → T-04 → T-05 → T-07 → T-08` (**4,0 horas** en secuencia; `T-02` y `T-06` pueden ejecutarse en paralelo con `T-01` y `T-05` respectivamente). Las tareas `T-09` a `T-11` quedan planificadas para las guías posteriores de codificación de la API.

---

## 3. Selección del stack tecnológico (C3)

| Decisión | Elegido | Condiciones del servicio o del equipo que lo justifican | Alternativa descartada y razón |
|---|---|---|---|
| **Lenguaje y marco de trabajo** | **Java 25 (baseline 17+) + Spring Boot 4.0.8** (Arquitectura Hexagonal + Spring Data JPA) | (1) Estándar unificado de los 10 servicios del repositorio `resi-complex`; (2) soporte maduro para validación Bean Validation, Spring Security y OpenAPI 3.0.3; (3) tipado fuerte que reduce errores en máquinas de estado (visitas y correspondencia). | **Node.js + Express:** exigiría mantener un segundo ecosistema distinto al resto del equipo y mayor esfuerzo de estandarización de tipos y arquitectura hexagonal. |
| **Motor de base de datos** | **MySQL 8.0 (`InnoDB`, `utf8mb4`)** | (1) Estándar oficial acordado por el equipo en `ADR-004` y `06-data/modeling-conventions.md`; (2) transacciones ACID completas para registrar visitas + vehículos + zonas atómicamente; (3) soporte nativo de restricciones `CHECK`, roles y vistas en 8.0. | **MongoDB:** el dominio tiene relaciones estrictas (1:1 con vehículos, 1:N con preautorizaciones y N:M con zonas) y reglas de integridad que encajan mejor en un motor relacional. |
| **Herramienta de migraciones** | **Scripts SQL versionados `V1__`–`V4__`** (compatibles con **Flyway** y ejecutados al iniciar Docker) | (1) Reproducibles desde cero con un solo comando `docker compose down -v && docker compose up -d`; (2) formato 100 % compatible con Flyway configurado en Spring Boot (`SPRING_FLYWAY_ENABLED=true`); (3) independencia del código compilado durante la fase de construcción de BD. | **Hibernate `ddl-auto=update`:** prohibido por arquitectura (`ddl-auto=validate` obligatorio) porque oculta cambios de esquema, no deja historial versionado y puede corromper datos en producción. |

---

## 4. Entorno local y verificación (C4)

Archivos en `09-microservices/services/09-access-control-service/`:
- `docker-compose.yml`: levanta el servicio `access-control-db` con imagen fijada `mysql:8.0.40`, `healthcheck`, volumen nombrado y montajes `:ro` de `./db/migrations` en `/docker-entrypoint-initdb.d` y `./db/tests` en `/tests`.
- `.env.example`: variables de ejemplo sin secretos reales (`.env` está excluido mediante `.gitignore`).

| Paso | Comando (desde `09-microservices/services/09-access-control-service/`) | Salida esperada |
|---|---|---|
| 1 | `docker --version` | `Docker version 24.x` o superior |
| 2 | `cp .env.example .env` | Sin salida (crea el archivo local ignorado por Git) |
| 3 | `docker compose down -v` | Elimina contenedor y volumen previo para asegurar inicio limpio |
| 4 | `docker compose up -d` | `Container access-control-db Started` |
| 5 | `docker compose ps` | Servicio `access-control-db` con estado `Up ... (healthy)` |
| 6 | `docker compose logs access-control-db` | Ejecución de `/docker-entrypoint-initdb.d/V1__create_schema.sql` hasta `V4__seed.sql` sin `ERROR` y mensaje `ready for connections` |

---

## 5. Estrategia de versionamiento (C5)

- **Ramas del equipo:**
  - `main`: versión estable consolidada.
  - `dev`: rama de integración del equipo (destino de todas las solicitudes de cambio).
  - `g2/access-control-service-julianlp-hub`: rama individual para la Guía 2, creada desde `dev`.
  - **Reglas:** prohibido hacer commits directos en `dev` o `main`, prohibido `git push --force` sobre ramas compartidas o de entrega, y prohibido modificar carpetas de otros servicios.
- **Convención de commits (Conventional Commits):**
  Formato obligatorio: `<tipo>(<alcance>): <descripción en minúscula, en imperativo y sin punto final>`.
  - `chore(access-control): configurar docker compose y variables de entorno`
  - `docs(access-control): definir plan de construccion y estandar de codificacion`
  - `feat(access-control): crear esquema y tablas en V1`
  - `feat(access-control): agregar restricciones, indices, vista y trigger en V2`
  - `feat(access-control): definir roles de minimo privilegio en V3`
  - `test(access-control): agregar datos de prueba V4 y script pruebas.sql`
- **Solicitud de cambio (Pull Request):**
  Se abre desde `g2/access-control-service-julianlp-hub` hacia `dev` utilizando la plantilla del equipo (`.github/pull_request_template.md`), detallando qué cambia, cómo se reproduce desde cero y la lista de verificación.
