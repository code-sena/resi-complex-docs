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
| `AlexandraVargass` | `03-units-service`, `04-people-service` | `units`, `commercial_establishments`, `persons`, `unit_occupancies`, `person_phones`, `outbox` | MySQL 8 | `g1/03-units-service-AlexandraVargass` | #27 |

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

### Aprendiz `@AlexandraVargass`

**Servicio(s):** `03-units-service`, `04-people-service` · **Rama:** `g1/03-units-service-AlexandraVargass` · **Solicitud de integración:** #27

#### 4.1 Archivos de mi entrega

| Artefacto | Archivo | Origen («nuevo» o commit mío anterior, con su enlace) | Qué ajusté o agregué |
|---|---|---|---|
| M1 Modelo conceptual | `09-microservices/services/03-units-service/data-model.md` | Nuevo (partiendo de mis servicios `resi-complex-units-service` commit `97cea5e` y `resi-complex-people-service` commit `5687d71`) | Diagrama conceptual Mermaid con 6 entidades propias, cardinalidades mín/máx, atributo multivaluado `person_phones`, externas marcadas (`02-auth-service`, `06-billing-service`) y traza a `FR02`–`FR04`, `FR21` |
| M2 Modelo lógico y cuadro de reglas | `09-microservices/services/03-units-service/data-model.md` y `09-microservices/services/04-people-service/data-model.md` | Ajustado sobre borradores previos de `dev` y mis migraciones Flyway `V1__init_units.sql` y `V1__init_people.sql` | 6 tablas (`units`, `commercial_establishments`, `persons`, `person_phones`, `unit_occupancies`, `outbox`), `CHAR(36)` PK, 3 FKs internas con `ON DELETE`, referencias externas sin FK, auditoría completa (`created_by`/`updated_by`) y `deleted_at` en el 100 % de las tablas, 8 índices y cuadro de 6 reglas |
| M3 Normalización | `09-microservices/services/03-units-service/normalization.md` | Nuevo | Normalización paso a paso `0FN → 1FN → 2FN → 3FN` con dependencias funcionales escritas de 2 tablas propias: ocupaciones/contactos (llave compuesta + 1FN multivaluado `person_phones` + 2FN parcial) y unidades comerciales (1FN horarios + 3FN transitiva `commercial_establishments`) |
| Sección del índice | `06-data/models.md` | Ajustado sobre `dev` | Encabezados `## Servicio: 03-units-service` y `## Servicio: 04-people-service` con motor MySQL 8.0, `@AlexandraVargass` y enlaces a `data-model.md`, `normalization.md` y `data-security.md` |
| D1 Diccionario | `06-data/data-dictionary.md` | Nuevo | Sección `@AlexandraVargass` con el 100 % de las 71 columnas de las 6 tablas y los 9 campos obligatorios, idéntico al modelo lógico |
| D2 Verificación del estándar | `09-microservices/services/03-units-service/data-model.md` | Nuevo | Verificación de las 9 reglas (`R1`–`R9`) de `06-data/modeling-conventions.md` sobre todas las tablas, documentando correcciones (`person` → `persons`, `VARCHAR(36)` → `CHAR(36)`, `created_by`/`updated_by`) |
| D3 Motor | `09-microservices/services/03-units-service/data-model.md` | Nuevo | Justificación de MySQL 8.0 (`InnoDB`) con 4 condiciones concretas del servicio y 2 alternativas descartadas (MongoDB y Redis) |
| D4 Políticas | `09-microservices/services/03-units-service/data-security.md` | Nuevo | 6 políticas concretas (2 integridad, 2 confidencialidad, 2 disponibilidad) sobre las 6 tablas, TLS 1.3, delegación de credenciales con hash y sal (`BCrypt`) en `02-auth-service`, respaldos `mysqldump`+`binlog` (RPO ≤ 1 h) y prueba mensual de restauración |
| D5 Roles y datos personales | `09-microservices/services/03-units-service/data-security.md` | Nuevo | Matriz de 4 roles contra el 100 % de las 6 tablas (mínimo privilegio, usuario de app separado de migraciones) y tabla completa de tratamiento de datos personales (Ley 1581 de 2012) |
| D6 Propiedad | `09-microservices/data-ownership-matrix.md` | Nuevo | 6 filas de propiedad de `Unit`, `CommercialEstablishment`, `Person`, `PersonPhone`, `UnitOccupancy` y `Outbox` con `@AlexandraVargass` |

**Qué reutilicé (2 a 4 líneas):**
Se reutilizaron las definiciones base de dominio y contratos de `03-units-service` (`FR02`–`FR04`) y `04-people-service` (`FR21`), junto con mis implementaciones previas en los repositorios `resi-complex-units-service` (commit `97cea5e`) y `resi-complex-people-service` (commit `5687d71`).

**Qué ajusté para llegar al estándar de la rúbrica (2 a 4 líneas):**
Se unificaron ambos servicios pequeños bajo un mismo alcance de 6 tablas; se normalizó la migración inicial separando `commercial_establishments` (3FN) y `person_phones` (1FN), se corrigió `person` a plural `persons` (`R1`), se estandarizó `CHAR(36)` (`R4`) y se añadieron `created_by`, `updated_by` y `deleted_at` al 100 % de las tablas (`R6`), manteniendo cero FKs entre servicios (`R9`).

**Qué hice nuevo (2 a 4 líneas):**
Se elaboraron desde cero el modelo conceptual y lógico completo con diagramas Mermaid, las pruebas de normalización `0FN → 3FN` en `normalization.md`, la verificación `R1`–`R9` y justificación del motor MySQL 8.0, el diccionario completo de 71 columnas en `06-data/data-dictionary.md`, las políticas CIA, matriz de 4 roles y tratamiento Ley 1581 en `data-security.md`, y las filas en `data-ownership-matrix.md`.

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
| 2026-11-26 | `docs(g1): registra propiedad de 03-units-service y 04-people-service` y `docs(g1): vincula PR #27 en G1-README-entrega` |
| 2026-12-06 | `docs(g1): agrega modelo conceptual, logico y normalizacion de 03-units y 04-people` y `docs(g1): completa diccionario, seguridad Ley 1581, matriz de propiedad y README` |

#### 4.4 Uso de inteligencia artificial (obligatorio)

| Herramienta | Para qué la usé | Qué verifiqué o cambié después |
|---|---|---|
| Antigravity (asistente IA) | Revisar lista de verificación contra `Rubricas_G1.md`, estructurar borradores de diagramas Mermaid, normalización `0FN → 3FN`, diccionario de 71 columnas y políticas de seguridad | Contrasté cada tabla y columna contra mis migraciones reales (`V1__init_units.sql`, `V1__init_people.sql`), verifiqué las 9 reglas de `06-data/modeling-conventions.md`, confirmé cero FKs entre microservicios y validé la coherencia 1:1 entre `data-model.md` y `data-dictionary.md` |

#### 4.5 Declaración de autoría

Declaro que el contenido de mis archivos y de mis secciones es de mi autoría, que lo que reutilicé está indicado en 4.1, que no entregué como propio material del instructor, plantillas sin diligenciar ni contenido de otros aprendices, y que puedo explicar cada artefacto en la verificación oral.

Usuario de GitHub: `AlexandraVargass` · Fecha: `2026-12-06`
