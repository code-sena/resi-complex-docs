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
| `Trujillo7915` | `02-auth-service` | `users`, `roles`, `permissions`, `user_roles`, `role_permissions`, `refresh_tokens`, `outbox` | MySQL 8 | `g1/02-auth-service-Trujillo7915` | #26 |

## 3. Archivos compartidos

| Archivo | Qué escribe cada aprendiz |
|---|---|
| `09-microservices/service-catalog.md` | El equipo acuerda el catálogo; cada aprendiz completa la ficha de su servicio |
| `06-data/models.md` | `## Servicio: NN-<servicio>` con el motor, el usuario responsable y el enlace a su `data-model.md` |
| `06-data/data-dictionary.md` | `## Servicio: NN-<servicio> (@usuario)` con el diccionario de sus tablas |
| `06-data/modeling-conventions.md` | El equipo declara ≥ 6 reglas; cada aprendiz las verifica en su `data-model.md` |
| `09-microservices/data-ownership-matrix.md` | Las filas de las entidades de su servicio, con su usuario en la última columna |

## 4. Sección individual de cada aprendiz

> Copia el bloque de `Plantilla_README_Entrega_G1.md` una vez por aprendiz al final de esta sección desde tu propia rama `g1/<NN-servicio>-<usuario>` y diligéncialo completamente.

### Aprendiz `@Trujillo7915`

**Servicio(s):** `02-auth-service` · **Rama:** `g1/02-auth-service-Trujillo7915` · **Solicitud de integración:** #26

#### 4.1 Archivos de mi entrega

| Artefacto | Archivo | Origen («nuevo» o commit mío anterior, con su enlace) | Qué ajusté o agregué |
|---|---|---|---|
| M1 Modelo conceptual | `09-microservices/services/02-auth-service/data-model.md` | Base propia previa (`7d8fabb`) ampliada | Diagrama Mermaid con 5 entidades propias (`USER`, `ROLE`, `PERMISSION`, `REFRESH_TOKEN`, `OUTBOX_EVENT`), referencia externa `PERSON_REF_04` (`04-people-service`), cardinalidades min/max, 1:N y 2 N:M, y traza a `FR01`/`FR20`/`BR-01`..`BR-03` |
| M2 Modelo lógico y cuadro de reglas | `09-microservices/services/02-auth-service/data-model.md` | Base propia previa (`7d8fabb`) ampliada | `erDiagram` con tipos, 7 tablas con PK/FK internas con `ON DELETE`, `person_id` sin FK, auditoría y `deleted_at` en el 100 % de las tablas, 8 índices justificados y cuadro de 6 reglas de transformación |
| M3 Normalización | `09-microservices/services/02-auth-service/normalization.md` | Nuevo | Normalización paso a paso `0FN → 1FN → 2FN → 3FN` de 2 tablas propias (Caso 1 con llave compuesta y dependencia parcial; Caso 2 con dependencia transitiva) y dependencias funcionales escritas |
| Sección del índice | `06-data/models.md` | Base propia previa (`7d8fabb`) ampliada | Encabezado `## Servicio: 02-auth-service` con motor MySQL 8.0, `@Trujillo7915`, enlace a `data-model.md` y las 7 tablas |
| D1 Diccionario | `06-data/data-dictionary.md` | Nuevo | Sección `## Servicio: 02-auth-service (@Trujillo7915)` con el 100 % de las columnas de las 7 tablas (9 columnas obligatorias y marca de dato personal), idéntica al modelo lógico |
| D2 Verificación del estándar | `09-microservices/services/02-auth-service/data-model.md` | Nuevo | Verificación de las 9 reglas (`R1`–`R9`) de `06-data/modeling-conventions.md` sobre el 100 % de las 7 tablas con correcciones registradas |
| D3 Motor | `09-microservices/services/02-auth-service/data-model.md` | Base propia previa (`7d8fabb`) ampliada | Justificación de MySQL 8.0 con 4 condiciones concretas de `02-auth-service`, descarte argumentado de MongoDB y coherencia con `ADR-004` |
| D4 Políticas | `09-microservices/services/02-auth-service/data-security.md` | Nuevo | 8 políticas concretas (3 integridad, 3 confidencialidad con BCrypt hash+sal y TLS 1.3, 2 disponibilidad con respaldo y prueba mensual de restauración) |
| D5 Roles y datos personales | `09-microservices/services/02-auth-service/data-security.md` | Nuevo | Matriz de 4 roles contra el 100 % de las 7 tablas (mínimo privilegio, usuario de migraciones separado) y tabla Ley 1581 de 2012 para `users.email` y `refresh_tokens.client_ip` |
| D6 Propiedad | `09-microservices/data-ownership-matrix.md` | Nuevo | 7 filas para todas las entidades propias de `02-auth-service` sin choque de propiedad con compañeros |

**Qué reutilicé (2 a 4 líneas):**
Reutilicé el esquema base propio de `02-auth-service` (`iam_db`) publicado por `@Trujillo7915` en `dev` (commit `7d8fabb`: tablas iniciales `users`, `refresh_tokens` y `outbox`) junto con los requisitos `FR01`/`FR20` y decisiones `ADR-004`, `ADR-005` y `ADR-006`.

**Qué ajusté para llegar al estándar de la rúbrica (2 a 4 líneas):**
Expandí y normalicé el modelo RBAC separando `roles`, `permissions`, `user_roles` y `role_permissions` (7 tablas totales), completé las columnas de auditoría (`created_by`, `updated_by`) y borrado lógico (`deleted_at`) en el 100 % de las tablas, nombré explícitamente todas las restricciones (`pk_`, `fk_`, `uq_`, `chk_`, `idx_`) y documenté `users.person_id` como referencia lógica sin FK hacia `04-people-service`.

**Qué hice nuevo (2 a 4 líneas):**
Elaboré desde cero los diagramas Mermaid conceptual y lógico con cuadro de 6 reglas de transformación, el documento de normalización `normalization.md` (dos tablas propias de 0FN a 3FN), el diccionario completo del 100 % de columnas en `06-data/data-dictionary.md`, el documento `data-security.md` (8 políticas CIA, matriz de 4 roles y tratamiento Ley 1581) y las 7 filas de propiedad en `09-microservices/data-ownership-matrix.md`.

#### 4.2 Autoverificación de mínimos

Producto 1:
- [x] M1 ≥ 4 entidades propias, ≥ 3 relaciones con cardinalidad mínima y máxima, ≥ 1 1:N, ≥ 1 N:M (o multivaluado declarado), externas marcadas, traza a requisitos
- [x] M2 ≥ 5 tablas con PK; FK solo internas; referencias externas sin FK; auditoría y borrado lógico; ≥ 2 índices; cuadro de ≥ 4 reglas; `erDiagram` con tipos
- [x] M3 ≥ 2 tablas de 0FN a 3FN con dependencias funcionales (una con llave compuesta y una con transitiva)
- [x] Sección de mi servicio en `06-data/models.md`

Producto 2:
- [x] D1 diccionario del 100 % de mis columnas, idéntico a mi modelo lógico
- [x] D2 ≥ 6 reglas del estándar verificadas sobre todas mis tablas
- [x] D3 motor con ≥ 3 condiciones y 1 alternativa descartada
- [x] D4 ≥ 6 políticas (2 por principio), con hash y sal, TLS, respaldo y prueba de restauración
- [x] D5 matriz de ≥ 3 roles contra todas mis tablas y tratamiento de datos personales
- [x] D6 filas de mis entidades en la matriz de propiedad

#### 4.3 Días de trabajo

| Día | Qué avancé (mensaje del commit) |
|---|---|
| 2026-11-26 | `docs(g1): registra propiedad del servicio 02-auth-service` y `docs(g1): vincula numero de PR #26 en tabla de propiedad de 02-auth-service` |
| 2026-12-06 | `docs(g1): completar modelo conceptual, logico y normalizacion de 02-auth-service` y `docs(g1): agregar diccionario, politicas de seguridad y matriz de propiedad de 02-auth-service` |

#### 4.4 Uso de inteligencia artificial (obligatorio)

| Herramienta | Para qué la usé | Qué verifiqué o cambié después |
|---|---|---|
| Antigravity (asistente IA) | Revisar lista de verificación contra `Rubricas_G1.md`, estructurar diagramas Mermaid conceptual/lógico, redactar los pasos `0FN → 3FN`, el diccionario de columnas y las políticas CIA/Ley 1581 | Verifiqué correspondencia 1:1 entre cada columna del modelo lógico y `06-data/data-dictionary.md`, coherencia con `ADR-004`/`ADR-005`/`ADR-006`, cero FKs hacia `04-people-service`, auditoría/borrado lógico en las 7 tablas y reglas de autoría |

#### 4.5 Declaración de autoría

Declaro que el contenido de mis archivos y de mis secciones es de mi autoría, que lo que reutilicé está indicado en 4.1, que no entregué como propio material del instructor, plantillas sin diligenciar ni contenido de otros aprendices, y que puedo explicar cada artefacto en la verificación oral.

Usuario de GitHub: `Trujillo7915` · Fecha: `2026-12-06`
