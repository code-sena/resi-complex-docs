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
| `@julianlp-hub` | `09-access-control-service` | `visits`, `visitor_vehicles`, `visitor_preauthorizations`, `access_zones`, `visit_access_zones`, `correspondence` | MySQL 8.0 | `g1/09-access-control-service-julianlp-hub` | #29 |

## 3. Archivos compartidos

| Archivo | Qué escribe cada aprendiz |
|---|---|
| `09-microservices/service-catalog.md` | El equipo acuerda el catálogo; cada aprendiz completa la ficha de su servicio |
| `06-data/models.md` | `## Servicio: NN-<servicio>` con el motor, el usuario responsable y el enlace a su `data-model.md` |
| `06-data/data-dictionary.md` | `## Servicio: NN-<servicio> (@usuario)` con el diccionario de sus tablas |
| `06-data/modeling-conventions.md` | El equipo declara ≥ 6 reglas; cada aprendiz las verifica en su `data-model.md` |
| `09-microservices/data-ownership-matrix.md` | Las filas de las entidades de su servicio, con su usuario en la última columna |

## 4. Sección individual de cada aprendiz

### Aprendiz `@julianlp-hub`

**Servicio(s):** `09-access-control-service` · **Rama:** `g1/09-access-control-service-julianlp-hub` · **Solicitud de integración:** #29

#### 4.1 Archivos de mi entrega

| Artefacto | Archivo | Origen («nuevo» o commit mío anterior, con su enlace) | Qué ajusté o agregué |
|---|---|---|---|
| M1 Modelo conceptual | `09-microservices/services/09-access-control-service/data-model.md` | Commit propio `1137643` (borrador inicial) + ampliación nueva | Agregué diagrama conceptual Mermaid completo con 5 entidades propias, relaciones con cardinalidad mín/máx, referencias externas marcadas y tabla de trazas a `FR12`–`FR16`, `FR22`. |
| M2 Modelo lógico y cuadro de reglas | `09-microservices/services/09-access-control-service/data-model.md` | Nuevo sobre borrador propio `1137643` | Expandí de 2 a 6 tablas en 3FN (`visits`, `visitor_vehicles`, `visitor_preauthorizations`, `access_zones`, `visit_access_zones`, `correspondence`), `CHAR(36)`, 0 FK entre servicios, auditoría completa, 7 índices y cuadro de 6 reglas. |
| M3 Normalización | `09-microservices/services/09-access-control-service/normalization.md` | Nuevo | Normalización paso a paso `0FN → 1FN → 2FN → 3FN` de dos tablas propias (llave compuesta/parcial y dependencia transitiva) con dependencias funcionales. |
| Sección del índice | `06-data/models.md` | Nuevo | Agregué sección `## Servicio: 09-access-control-service` con motor, responsable y enlaces. |
| D1 Diccionario | `06-data/data-dictionary.md` | Nuevo | Diccionario completo del 100 % de las columnas de las 6 tablas con los 9 campos exigidos y marca de dato personal. |
| D2 Verificación del estándar | `09-microservices/services/09-access-control-service/data-model.md` | Nuevo | Verificación de las 9 reglas (`R1`–`R9`) de `06-data/modeling-conventions.md` sobre todas mis tablas con correcciones aplicadas. |
| D3 Motor | `09-microservices/services/09-access-control-service/data-model.md` | Nuevo | Justificación de MySQL 8.0 (`InnoDB`) con 4 condiciones concretas del servicio y descarte de MongoDB. |
| D4 Políticas | `09-microservices/services/09-access-control-service/data-security.md` | Nuevo | 6 políticas concretas (2 integridad, 2 confidencialidad, 2 disponibilidad), PIN con hash+sal BCrypt, TLS 1.3, respaldos y pruebas mensuales de restauración. |
| D5 Roles y datos personales | `09-microservices/services/09-access-control-service/data-security.md` | Nuevo | Matriz de 3 roles (`access_control_app`, `access_control_readonly`, `access_control_migrations`) sobre el 100 % de tablas + tabla de tratamiento Ley 1581 de 2012. |
| D6 Propiedad | `09-microservices/data-ownership-matrix.md` | Nuevo | 6 filas correspondientes a las entidades dueñas de `09-access-control-service` y su sincronización por REST/RabbitMQ. |

**Qué reutilicé (2 a 4 líneas):**  
Reutilicé la base inicial que yo mismo había documentado en el commit `1137643` para `09-access-control-service` (`README.md`, `events.md` y el primer borrador de `visits` y `correspondence` en `data-model.md`), así como las convenciones compartidas del equipo en `06-data/modeling-conventions.md` y `09-microservices/service-catalog.md`.

**Qué ajusté para llegar al estándar de la rúbrica (2 a 4 líneas):**  
Estandaricé los tipos de UUID de `VARCHAR(36)` a `CHAR(36)` (`R4`), separé los datos del vehículo y la preautorización fuera de `visits` para cumplir 3FN, agregué las columnas de auditoría faltantes (`created_by`, `updated_by`) en todas las tablas (`R6`), reemplacé el PIN en texto plano por `pickup_pin_hash` con BCrypt y renombré índices/restricciones según `R7` y `R8`.

**Qué hice nuevo (2 a 4 líneas):**  
Creé el modelo conceptual con trazas, la relación N:M `visits` ↔ `access_zones` mediante `visit_access_zones`, el documento completo `normalization.md`, la verificación del estándar (D2), la justificación del motor (D3), `data-security.md` con políticas CIA, matriz de roles y Ley 1581 (D4 y D5), el diccionario completo del 100 % de columnas (D1) y mis filas en la matriz de propiedad (D6).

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
| 2026-12-05 | `docs(g1): registra propiedad del servicio 09-access-control-service` y `docs(g1): completa modelo conceptual, logico y normalizacion de 09-access-control-service` |
| 2026-12-06 | `docs(g1): completa diccionario, estandar, motor, seguridad y cierre README de 09-access-control-service` |

#### 4.4 Uso de inteligencia artificial (obligatorio)

| Herramienta | Para qué la usé | Qué verifiqué o cambié después |
|---|---|---|
| Antigravity (Gemini) | Apoyo para estructurar las tablas de documentación en Markdown/Mermaid, revisar el cumplimiento de cada criterio de `Rubricas_G1.md` y verificar la consistencia entre el modelo lógico y el diccionario de datos. | Verifiqué personalmente que todas las entidades, requisitos (`FR12`–`FR16`, `FR22`), reglas de negocio (`BR-13`, `BR-14`), tipos `CHAR(36)` y motor MySQL 8.0 coincidieran con `09-microservices/service-catalog.md` y `06-data/modeling-conventions.md` de mi equipo, y revisé cada dependencia funcional para poder sustentarla oralmente. |

#### 4.5 Declaración de autoría

Declaro que el contenido de mis archivos y de mis secciones es de mi autoría, que lo que reutilicé está indicado en 4.1, que no entregué como propio material del instructor, plantillas sin diligenciar ni contenido de otros aprendices, y que puedo explicar cada artefacto en la verificación oral.

Usuario de GitHub: `@julianlp-hub`  Fecha: `2026-12-06`
