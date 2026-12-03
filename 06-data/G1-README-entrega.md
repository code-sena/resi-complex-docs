# README de entrega · Guía 1: Modelo de datos del software

> Este archivo pertenece a la **base común del equipo** en `06-data/G1-README-entrega.md`. La tabla de la sección 2 tiene **una fila por aprendiz**, y la sección 4 tiene **una subsección por aprendiz**. Cada aprendiz edita **solo su fila y su subsección**, desde su propia rama `g1/<NN-servicio>-<usuario>`. Borra las instrucciones entre `>` en tu sección cuando la diligencies.
>
> No escribas nombres completos, números de documento, teléfonos ni correos. Identifícate **solo con tu usuario de GitHub**.

## 1. Datos del equipo

| Campo | Valor |
|---|---|
| Ficha | 3239188 |
| Repositorio | `code-sena/resi-complex-docs` |
| Proyecto | `resi-complex` (Plataforma de gestión para conjuntos residenciales mixtos) |
| Rama de integración (destino de las solicitudes de integración) | `dev` |
| Catálogo de servicios acordado | `09-microservices/service-catalog.md` (fecha del commit del acuerdo: `2026-11-21`, commit `7d8fabb`) |
| Estándar de nombrado y modelado del equipo | `06-data/modeling-conventions.md` |
| Tipo de identificador del equipo | `UUID` (`CHAR(36)` en MySQL 8; justificado en `06-data/modeling-conventions.md`) |

## 2. Tabla de propiedad (una fila por aprendiz, registrada el 26 de noviembre)

> Cada servicio o conjunto de tablas tiene **un solo dueño**. `01-api-gateway` no sirve como único servicio. Si tu servicio tiene menos de 4 entidades propias, agrega un segundo servicio o un conjunto acotado de tablas. Agrega **solo tu fila** desde tu rama `g1/<NN-servicio>-<usuario>`.

| Usuario de GitHub | Servicio(s) a cargo | Tablas a cargo | Motor | Rama | Solicitud de integración |
|---|---|---|---|---|---|
| `FelixJRbyte` | `06-billing-service`, `07-finance-service` | `administration_fees`, `payments`, `tariff_configs`, `expense_proposals`, `approvals`, `outbox`, `processed_events` | MySQL 8 | `g1/06-billing-service-FelixJRbyte` | #28 |

## 3. Archivos compartidos

| Archivo | Qué escribe cada aprendiz |
|---|---|
| `09-microservices/service-catalog.md` | El equipo acuerda el catálogo; cada aprendiz completa la ficha de su servicio |
| `06-data/models.md` | `## Servicio: NN-<servicio>` con el motor, el usuario responsable y el enlace a su `data-model.md` |
| `06-data/data-dictionary.md` | `## Servicio: NN-<servicio> (@usuario)` con el diccionario de sus tablas |
| `06-data/modeling-conventions.md` | El equipo declara ≥ 6 reglas; cada aprendiz las verifica en su `data-model.md` |
| `09-microservices/data-ownership-matrix.md` | Las filas de las entidades de su servicio, con su usuario en la última columna |

## 4. Sección individual de cada aprendiz

### Aprendiz @FelixJRbyte

**Servicio(s) a cargo:** `06-billing-service`, `07-finance-service` · **Rama:** `g1/06-billing-service-FelixJRbyte` · **Solicitud de integración:** `#28`

#### 4.1 Origen de mis archivos (qué reutilicé, qué ajusté, qué hice nuevo)

| Archivo | Estado | De dónde viene y qué hice |
|---|---|---|
| `09-microservices/services/06-billing-service/data-model.md` | **Ajustado** | Partió de mi documento inicial de Fase 1 en este repositorio (commit `928f8f2`, 2026-11-20, esquema legado `fees` con `VARCHAR(36)`). Lo reescribí completamente al estándar de la Guía 1: agregué modelo conceptual Mermaid (`M1`) con `TARIFF_CONFIG`, `ADMINISTRATION_FEE`, `PAYMENT`, `EXPENSE_PROPOSAL`, `APPROVAL` y referencias externas `*_REF_*`, traza a `FR`/`HU`/`BR`, reglas de transformación, diagrama lógico y DDL MySQL 8.0 de las 7 tablas (`M2`), verificación de `R1`–`R9` (`D2`) y justificación del motor (`D3`). |
| `09-microservices/services/07-finance-service/data-model.md` | **Ajustado** | Partió de mi documento inicial de Fase 1 en este repositorio (commit `639cec4`, 2026-11-20, esquema legado `expense_votes` con `VARCHAR(36)`). Lo alineé completamente al esquema final `finance_approval_db` (`expense_proposals`, `approvals`, `outbox`) con `CHAR(36)`, columnas de auditoría/borrado lógico (`R6`), `chk_approvals_immutable`, `uq_approvals_proposal_member` y enlaces cruzados a la entrega unificada. |
| `09-microservices/services/06-billing-service/normalization.md` | **Nuevo** | Creado desde cero para `M3`: normalización paso a paso `0FN → 1FN → 2FN → 3FN` con dependencias funcionales escritas y estado antes/después sobre dos conjuntos de tablas propios (`tariff_configs`/`administration_fees`/`payments` y `expense_proposals`/`approvals`), ambos con llave primaria compuesta (2FN) y dependencia transitiva (3FN), más justificación de desnormalizaciones controladas (`unit_type_at_generation`, `total_amount`, `paid_amount`, `balance`, `approvals_count`, `rejections_count`). |
| `09-microservices/services/06-billing-service/data-security.md` | **Nuevo** | Creado desde cero para `D4` y `D5`: 8 políticas concretas (Integridad, Confidencialidad y Disponibilidad), TLS 1.2+/1.3, respaldos diarios + binlog y prueba mensual de restauración, matriz de 4 roles de BD (`app_billing`, `app_finance`, `auditor_lectura`, `migraciones_flyway`) contra el 100 % de las 7 tablas, y tabla de tratamiento de datos personales conforme a la Ley 1581 de 2012. |
| `06-data/models.md` (mis secciones `06-billing-service` y `07-finance-service`) | **Ajustado** | Partió de las secciones base de `billing-service` y `finance-approval-service` existentes en `dev`. Actualicé únicamente mis dos secciones al formato de índice de la Guía 1 (`## Servicio: 06-billing-service` y `## Servicio: 07-finance-service`, `@FelixJRbyte`, MySQL 8.0, enlaces a `data-model.md`), agregué `tariff_configs` y alineé las columnas `created_by`/`updated_by`/`deleted_at` y `administration_fee_id`. |
| `06-data/data-dictionary.md` (mis secciones) | **Nuevo** | Agregué las secciones `06-billing-service (@FelixJRbyte)` y `07-finance-service (@FelixJRbyte)` con las 9 columnas reglamentarias cubriendo el 100 % de las columnas de las 7 tablas en coincidencia exacta con `data-model.md`. |
| `09-microservices/data-ownership-matrix.md` (mis filas) | **Nuevo** | Agregué las 7 filas de propiedad de `TariffConfig`, `AdministrationFee`, `Payment`, `ExpenseProposal`, `Approval`, `Outbox` y `ProcessedEvents` con copias, sincronización RabbitMQ/REST y responsable `@FelixJRbyte`. |
| `06-data/G1-README-entrega.md` (mi fila y mi sección 4) | **Nuevo** | Registré mi fila de propiedad y vinculé el PR `#28` el 2026-11-27 (commits `7e97a44` y `83e9f4a`) y completé mi sección 4 el 2026-12-03. |

#### 4.2 Autoverificación antes de entregar

- [x] Mis archivos existen en mi rama `g1/06-billing-service-FelixJRbyte` y mi solicitud de integración `#28` está abierta hacia `dev`.
- [x] Todos los diagramas Mermaid se muestran correctamente en GitHub.
- [x] El modelo conceptual tiene ≥ 4 entidades propias (`TARIFF_CONFIG`, `ADMINISTRATION_FEE`, `PAYMENT`, `EXPENSE_PROPOSAL`, `APPROVAL` + infraestructura `OUTBOX`, `PROCESSED_EVENTS`), cardinalidades mínimas y máximas, relación `1:N` y `N:M` (más atributos multivaluados declarados y resueltos), y marca las entidades externas (`UNIT_REF_03`, `PERSON_REF_04`, `USER_REF_02`).
- [x] El modelo lógico no tiene llaves foráneas hacia tablas de otros servicios; todas las referencias externas son `<entidad>_id` con dueño y mecanismo de sincronización, y las 7 tablas llevan auditoría y `deleted_at`.
- [x] `normalization.md` muestra `0FN → 1FN → 2FN → 3FN` en dos conjuntos propios con llave compuesta (2FN) y dependencia transitiva (3FN), con dependencias funcionales escritas y justificación de desnormalizaciones controladas.
- [x] Mi sección en `06-data/data-dictionary.md` cubre el 100 % de las columnas de mis 7 tablas y coincide exactamente con `data-model.md`.
- [x] `data-security.md` tiene 8 políticas concretas (Integridad, Confidencialidad y Disponibilidad), matriz de 4 roles contra el 100 % de las tablas y tabla de datos personales bajo Ley 1581 de 2012.
- [x] `09-microservices/data-ownership-matrix.md` tiene todas las filas de mis entidades con `@FelixJRbyte` y `06-data/models.md` enlaza mis servicios.
- [x] No modifiqué archivos ni secciones de otros compañeros y no usé `git push --force`.
- [x] Tengo commits propios con mi usuario (`FelixJRbyte`) en al menos 2 días distintos del periodo (2026-11-27 y 2026-12-03).

#### 4.3 Días en los que trabajé

- **2026-11-27:** Creación de la rama `g1/06-billing-service-FelixJRbyte` desde `dev`, registro de propiedad de `06-billing-service` y `07-finance-service` en `06-data/G1-README-entrega.md`, apertura de la solicitud de integración `#28` y vinculación del número de PR (commits `7e97a44`, `83e9f4a`).
- **2026-12-03:** Elaboración y alineación completa de los artefactos `M1`, `M2`, `M3`, `D1`, `D2`, `D3`, `D4`, `D5`, `D6` (`06-billing-service/data-model.md`, `07-finance-service/data-model.md`, `normalization.md`, `data-security.md`, `06-data/models.md`, `06-data/data-dictionary.md`, `09-microservices/data-ownership-matrix.md`) y cierre de la sección 4 de `06-data/G1-README-entrega.md`.

#### 4.4 Declaración de uso de inteligencia artificial

- **¿Usé inteligencia artificial?:** Sí.
- **Herramienta(s):** OpenCode con modelo Gemini.
- **En qué partes la usé:** Apoyo en la estructuración y redacción de los diagramas Mermaid, verificación cruzada de consistencia entre el DDL de `data-model.md`, `06-data/models.md` y las 9 columnas del diccionario de datos (`06-data/data-dictionary.md`), y revisión de cumplimiento contra las rúbricas de la Guía 1 y las convenciones `R1`–`R9` del equipo.
- **Qué revisé, corregí o cambié por mi cuenta:** Validé todas las entidades, cardinalidades, reglas de negocio (`BR-10`–`BR-12`, `BR-15`, `INV-001`–`INV-005`, `AGGR-INV-001`–`AGGR-INV-002`) y alineación con mis microservicios Java/Flyway implementados (`resi-complex-billing-service` y `resi-complex-finance-approval-service`), confirmé la separación de esquemas sin FKs cruzadas (`ADR-004`), verifiqué las dependencias funcionales en `0FN → 3FN` y la aplicación de políticas de inmutabilidad append-only y Ley 1581 de 2012.

#### 4.5 Declaración de autoría

Declaro que el trabajo de mi servicio fue realizado por mí y que puedo explicar en clase cualquier decisión de mi modelo de datos, normalización, diccionario y políticas de seguridad.

- **Usuario de GitHub:** `FelixJRbyte` · **Fecha:** `2026-12-03`
