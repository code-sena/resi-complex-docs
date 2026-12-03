# Diccionario de datos del equipo — `resi-complex`

> **Archivo compartido de la Guía 1 (Artefacto D1).**  
> Cada aprendiz agrega al final de este archivo **únicamente su sección** desde su rama `g1/<NN-servicio>-<usuario>`, sin modificar ni borrar las secciones de sus compañeros.  
> El diccionario debe cubrir el **100 % de las tablas y columnas** del servicio y coincidir exactamente con el modelo lógico en `09-microservices/services/NN-<servicio>/data-model.md`.

## Formato obligatorio por servicio

```markdown
## Servicio: NN-<servicio> (@usuario)

| Tabla | Columna | Tipo | Tamaño | Nulo | Restricciones | Dominio / valores | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|
| `nombre_tabla` | `nombre_columna` | VARCHAR | 255 | No | UNIQUE | Descripción del dominio | Para qué sirve la columna | Sí / No |
```

---

<!-- Cada aprendiz agrega su sección debajo de esta línea desde su rama g1/<NN-servicio>-<usuario> -->

## Servicio: 06-billing-service (@FelixJRbyte)

> Esquema `billing_db` (MySQL 8.0, `InnoDB`, `utf8mb4_unicode_ci`). Coincide al 100 % con `09-microservices/services/06-billing-service/data-model.md`.

| Tabla | Columna | Tipo | Tamaño | Nulo | Restricciones | Dominio / valores | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|
| `tariff_configs` | `id` | `CHAR` | 36 | No | `PRIMARY KEY` | UUID v4 | Identificador único de la configuración tarifaria | No |
| `tariff_configs` | `unit_type` | `VARCHAR` | 20 | No | `uq_tariff_configs_type_effective`, `chk_tariff_configs_unit_type` | `RESIDENTIAL`, `COMMERCIAL` | Tipo de unidad al que aplica la tarifa mensual | No |
| `tariff_configs` | `monthly_amount` | `DECIMAL` | 12,2 | No | `chk_tariff_configs_amount` (`> 0`) | Pesos colombianos (COP > 0) | Valor mensual de administración en COP | No |
| `tariff_configs` | `effective_from` | `DATE` | — | No | `uq_tariff_configs_type_effective` | Fecha ISO `YYYY-MM-DD` | Fecha de inicio de vigencia de la tarifa | No |
| `tariff_configs` | `effective_to` | `DATE` | — | Sí | `chk_tariff_configs_dates` (`IS NULL OR >= effective_from`) | Fecha ISO o `NULL` (vigente) | Fecha de fin de vigencia de la tarifa | No |
| `tariff_configs` | `is_active` | `BOOLEAN` | — | No | `DEFAULT TRUE` | `TRUE` (vigente), `FALSE` (histórica) | Indica si la tarifa está activa para generación mensual | No |
| `tariff_configs` | `created_at` | `TIMESTAMP` | — | No | `DEFAULT CURRENT_TIMESTAMP` | Fecha/hora UTC | Marca temporal de creación del registro | No |
| `tariff_configs` | `updated_at` | `TIMESTAMP` | — | No | `DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` | Fecha/hora UTC | Marca temporal de última actualización | No |
| `tariff_configs` | `created_by` | `CHAR` | 36 | No | Ref externa `02-auth-service` (`iam_db.users.id`), sin FK | UUID v4 (`ADMINISTRATOR`) | Usuario administrador que registró la tarifa | Sí |
| `tariff_configs` | `updated_by` | `CHAR` | 36 | Sí | Ref externa `02-auth-service` (`iam_db.users.id`), sin FK | UUID v4 o `NULL` | Usuario administrador que modificó la tarifa | Sí |
| `tariff_configs` | `deleted_at` | `TIMESTAMP` | — | Sí | `DEFAULT NULL` | Fecha/hora UTC o `NULL` (activo) | Marca temporal de borrado lógico | No |
| `administration_fees` | `id` | `CHAR` | 36 | No | `PRIMARY KEY` | UUID v4 | Identificador único de la cuota de administración | No |
| `administration_fees` | `unit_id` | `CHAR` | 36 | No | `uq_administration_fees_unit_period`; ref externa `03-units-service`, sin FK | UUID v4 | Identificador de la unidad facturada | No |
| `administration_fees` | `tariff_config_id` | `CHAR` | 36 | No | `fk_administration_fees_tariff_configs` → `tariff_configs(id)` `ON DELETE RESTRICT` | UUID v4 | Configuración tarifaria aplicada al emitir la cuota | No |
| `administration_fees` | `period` | `CHAR` | 7 | No | `uq_administration_fees_unit_period`, `chk_administration_fees_period` | Formato `YYYY-MM` (`01`–`12`) | Mes y año de facturación de la cuota | No |
| `administration_fees` | `unit_type_at_generation` | `VARCHAR` | 20 | No | `chk_administration_fees_unit_type` | `RESIDENTIAL`, `COMMERCIAL` | Instantánea inmutable del tipo de unidad al emitir (`INV-002`) | No |
| `administration_fees` | `total_amount` | `DECIMAL` | 12,2 | No | `chk_administration_fees_total_amount` (`> 0`) | Pesos colombianos (COP > 0) | Valor total de la cuota congelado al momento de emisión | No |
| `administration_fees` | `paid_amount` | `DECIMAL` | 12,2 | No | `DEFAULT 0.00`, `chk_administration_fees_paid_amount` (`>= 0 AND <= total_amount`) | Pesos colombianos (`0.00` a `total_amount`) | Suma acumulada de pagos aprobados aplicados a la cuota | No |
| `administration_fees` | `balance` | `DECIMAL` | 12,2 | No | `GENERATED ALWAYS AS (total_amount - paid_amount) STORED` | Pesos colombianos (`>= 0.00`) | Saldo pendiente calculado automáticamente por el motor | No |
| `administration_fees` | `due_date` | `DATE` | — | No | `NOT NULL` | Fecha ISO `YYYY-MM-DD` | Fecha límite de pago oportuno de la cuota | No |
| `administration_fees` | `status` | `VARCHAR` | 20 | No | `DEFAULT 'PENDING'`, `chk_administration_fees_status` | `PENDING`, `PARTIALLY_PAID`, `PAID`, `OVERDUE` | Estado actual del ciclo de vida de la cuota | No |
| `administration_fees` | `created_at` | `TIMESTAMP` | — | No | `DEFAULT CURRENT_TIMESTAMP` | Fecha/hora UTC | Marca temporal de creación de la cuota | No |
| `administration_fees` | `updated_at` | `TIMESTAMP` | — | No | `DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` | Fecha/hora UTC | Marca temporal de última actualización de la cuota | No |
| `administration_fees` | `created_by` | `CHAR` | 36 | No | Ref externa `02-auth-service` (`iam_db.users.id`), sin FK | UUID v4 (`ADMINISTRATOR`) | Usuario que lanzó el proceso de generación mensual | Sí |
| `administration_fees` | `updated_by` | `CHAR` | 36 | Sí | Ref externa `02-auth-service` (`iam_db.users.id`), sin FK | UUID v4 o `NULL` | Último usuario que modificó el estado o saldo | Sí |
| `administration_fees` | `deleted_at` | `TIMESTAMP` | — | Sí | `DEFAULT NULL` | Fecha/hora UTC o `NULL` (activo) | Marca temporal de borrado lógico | No |
| `payments` | `id` | `CHAR` | 36 | No | `PRIMARY KEY` | UUID v4 | Identificador único del abono o pago | No |
| `payments` | `administration_fee_id` | `CHAR` | 36 | No | `fk_payments_administration_fees` → `administration_fees(id)` `ON DELETE RESTRICT` | UUID v4 | Cuota de administración a la cual se aplica el pago | No |
| `payments` | `payer_id` | `CHAR` | 36 | No | Ref externa `04-people-service` (`people_db.person.id`), sin FK | UUID v4 (propietario o arrendatario activo) | Persona natural que registra el pago (`BR-12`) | Sí |
| `payments` | `amount_paid` | `DECIMAL` | 12,2 | No | `chk_payments_amount_paid` (`> 0`) | Pesos colombianos (COP > 0) | Monto abonado en esta transacción de pago | No |
| `payments` | `payment_method` | `VARCHAR` | 30 | No | `DEFAULT 'BANK_TRANSFER'`, `chk_payments_method` | `BANK_TRANSFER`, `CASH`, `ONLINE` | Medio de pago utilizado para el abono | No |
| `payments` | `voucher_url` | `VARCHAR` | 255 | Sí | `NULL` permitido | URL HTTPS firmada de comprobante | Enlace al comprobante bancario o soporte de pago | Sí |
| `payments` | `status` | `VARCHAR` | 20 | No | `DEFAULT 'PENDING_VERIFICATION'`, `chk_payments_status` | `PENDING_VERIFICATION`, `APPROVED`, `REJECTED` | Estado de verificación administrativa del comprobante | No |
| `payments` | `verified_by` | `CHAR` | 36 | Sí | Ref externa `02-auth-service` (`iam_db.users.id`), sin FK | UUID v4 (`ADMINISTRATOR`) o `NULL` | Administrador que aprobó o rechazó el pago | Sí |
| `payments` | `paid_at` | `TIMESTAMP` | — | No | `DEFAULT CURRENT_TIMESTAMP` | Fecha/hora UTC | Fecha y hora en que se efectuó el abono | No |
| `payments` | `created_at` | `TIMESTAMP` | — | No | `DEFAULT CURRENT_TIMESTAMP` | Fecha/hora UTC | Marca temporal de creación del registro | No |
| `payments` | `updated_at` | `TIMESTAMP` | — | No | `DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` | Fecha/hora UTC | Marca temporal de verificación/actualización | No |
| `payments` | `created_by` | `CHAR` | 36 | No | Ref externa `02-auth-service` (`iam_db.users.id`), sin FK | UUID v4 | Usuario autenticado que registró el abono | Sí |
| `payments` | `updated_by` | `CHAR` | 36 | Sí | Ref externa `02-auth-service` (`iam_db.users.id`), sin FK | UUID v4 o `NULL` | Usuario administrador que actualizó la verificación | Sí |
| `payments` | `deleted_at` | `TIMESTAMP` | — | Sí | `DEFAULT NULL`, `chk_payments_append_only` (`deleted_at IS NULL`) | `NULL` (append-only) | Columna de borrado lógico bloqueada por regla contable | No |
| `outbox` | `id` | `CHAR` | 36 | No | `PRIMARY KEY` | UUID v4 | Identificador único del registro en outbox | No |
| `outbox` | `event_id` | `CHAR` | 36 | No | `uq_outbox_event_id` | UUID v4 | Identificador único del evento de dominio para deduplicación | No |
| `outbox` | `event_type` | `VARCHAR` | 100 | No | `NOT NULL` | `FeeGenerated`, `FeePaid`, `ExpenseProposalCreated`, `ExpenseProposalApproved`, `ExpenseProposalRejected` | Nombre del evento de dominio publicado | No |
| `outbox` | `aggregate_type` | `VARCHAR` | 100 | No | `NOT NULL` | `AdministrationFee`, `ExpenseProposal` | Nombre de la raíz de agregado emisora | No |
| `outbox` | `aggregate_id` | `CHAR` | 36 | No | `NOT NULL` | UUID v4 | Identificador de la entidad raíz del agregado | No |
| `outbox` | `payload` | `JSON` | — | No | `NOT NULL` | Objeto JSON válido sin PII sensible | Carga útil serializada del evento para RabbitMQ | No |
| `outbox` | `routing_key` | `VARCHAR` | 150 | No | `NOT NULL` | `billing.fee.*`, `finance.expense.*` | Clave de enrutamiento en el exchange `resicomplex.events` | No |
| `outbox` | `status` | `VARCHAR` | 20 | No | `DEFAULT 'PENDING'`, `chk_outbox_status` | `PENDING`, `PUBLISHED`, `FAILED` | Estado de entrega del evento al broker | No |
| `outbox` | `retry_count` | `INT` | — | No | `DEFAULT 0`, `chk_outbox_retry_count` (`>= 0`) | Entero `>= 0` | Contador de reintentos de publicación realizados | No |
| `outbox` | `processed_at` | `DATETIME` | 3 | Sí | `DEFAULT NULL` | Fecha/hora UTC con milisegundos o `NULL` | Instante de publicación exitosa en RabbitMQ | No |
| `outbox` | `error_message` | `TEXT` | — | Sí | `DEFAULT NULL` | Texto técnico o `NULL` | Detalle del último error técnico al publicar | No |
| `outbox` | `created_at` | `DATETIME` | 3 | No | `DEFAULT CURRENT_TIMESTAMP(3)` | Fecha/hora UTC con milisegundos | Instante de inserción transaccional del evento | No |
| `outbox` | `updated_at` | `DATETIME` | 3 | No | `DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3)` | Fecha/hora UTC con milisegundos | Instante de última actualización de despacho | No |
| `outbox` | `created_by` | `CHAR` | 36 | Sí | Ref externa `02-auth-service` (`iam_db.users.id`), sin FK | UUID v4 o `NULL` (proceso automático) | Usuario que originó la operación emisora del evento | Sí |
| `outbox` | `updated_by` | `CHAR` | 36 | Sí | Ref externa `02-auth-service` (`iam_db.users.id`), sin FK | UUID v4 o `NULL` (relay outbox) | Actor que actualizó el estado de despacho | Sí |
| `outbox` | `deleted_at` | `DATETIME` | 3 | Sí | `DEFAULT NULL` | Fecha/hora UTC o `NULL` (activo) | Marca temporal de archivado lógico tras retención | No |
| `processed_events` | `id` | `CHAR` | 36 | No | `PRIMARY KEY` | UUID v4 | Identificador único del registro de idempotencia | No |
| `processed_events` | `event_id` | `CHAR` | 36 | No | `uq_processed_events_event_id` | UUID v4 | Identificador del evento externo ya procesado | No |
| `processed_events` | `event_type` | `VARCHAR` | 100 | No | `NOT NULL` | `UnitRegistered`, `UnitUpdated`, `PersonRegistered` | Tipo del evento consumido desde RabbitMQ | No |
| `processed_events` | `processed_at` | `DATETIME` | 3 | No | `DEFAULT CURRENT_TIMESTAMP(3)` | Fecha/hora UTC con milisegundos | Instante en que se completó el procesamiento | No |
| `processed_events` | `created_at` | `DATETIME` | 3 | No | `DEFAULT CURRENT_TIMESTAMP(3)` | Fecha/hora UTC con milisegundos | Instante de creación del registro | No |
| `processed_events` | `updated_at` | `DATETIME` | 3 | No | `DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3)` | Fecha/hora UTC con milisegundos | Instante de última actualización | No |
| `processed_events` | `created_by` | `CHAR` | 36 | Sí | Ref externa `02-auth-service`, sin FK | `NULL` (consumidor RabbitMQ) o UUID v4 | Identificador técnico del proceso consumidor | No |
| `processed_events` | `updated_by` | `CHAR` | 36 | Sí | Ref externa `02-auth-service`, sin FK | `NULL` o UUID v4 | Identificador técnico de última actualización | No |
| `processed_events` | `deleted_at` | `DATETIME` | 3 | Sí | `DEFAULT NULL` | Fecha/hora UTC o `NULL` (activo) | Marca temporal de purga lógica tras retención | No |

## Servicio: 07-finance-service (@FelixJRbyte)

> Esquema `finance_approval_db` (alias local `finance_db`, MySQL 8.0, `InnoDB`, `utf8mb4_unicode_ci`). Coincide al 100 % con `09-microservices/services/07-finance-service/data-model.md` y `09-microservices/services/06-billing-service/data-model.md`. Nota: la tabla `outbox` en `finance_approval_db` comparte la estructura exacta documentada en la sección superior.

| Tabla | Columna | Tipo | Tamaño | Nulo | Restricciones | Dominio / valores | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|
| `expense_proposals` | `id` | `CHAR` | 36 | No | `PRIMARY KEY` | UUID v4 | Identificador único de la propuesta de gasto extraordinario | No |
| `expense_proposals` | `title` | `VARCHAR` | 150 | No | `NOT NULL` | Texto libre (1 a 150 caracteres) | Título resumido de la propuesta de gasto | No |
| `expense_proposals` | `description` | `TEXT` | — | No | `NOT NULL` | Texto descriptivo no vacío | Justificación técnica, alcance y cotización del gasto | No |
| `expense_proposals` | `amount` | `DECIMAL` | 12,2 | No | `chk_expense_proposals_amount` (`> 0`) | Pesos colombianos (COP > 0) | Monto estimado del gasto extraordinario en COP | No |
| `expense_proposals` | `voting_deadline` | `DATE` | — | No | `NOT NULL` | Fecha ISO `YYYY-MM-DD` | Fecha límite para recibir votos de la Junta Directiva | No |
| `expense_proposals` | `required_votes` | `INT` | — | No | `DEFAULT 3`, `chk_expense_proposals_quorum` (`> 0`) | Entero positivo | Número mínimo de votos coincidentes requeridos por quórum | No |
| `expense_proposals` | `approvals_count` | `INT` | — | No | `DEFAULT 0`, `chk_expense_proposals_counts` (`>= 0`) | Entero `>= 0` | Conteo acumulado de votos `APPROVED` | No |
| `expense_proposals` | `rejections_count` | `INT` | — | No | `DEFAULT 0`, `chk_expense_proposals_counts` (`>= 0`) | Entero `>= 0` | Conteo acumulado de votos `REJECTED` | No |
| `expense_proposals` | `status` | `VARCHAR` | 20 | No | `DEFAULT 'UNDER_REVIEW'`, `chk_expense_proposals_status` | `UNDER_REVIEW`, `APPROVED`, `REJECTED` | Estado actual del flujo de aprobación de la propuesta | No |
| `expense_proposals` | `created_at` | `TIMESTAMP` | — | No | `DEFAULT CURRENT_TIMESTAMP` | Fecha/hora UTC | Marca temporal de radicación de la propuesta | No |
| `expense_proposals` | `updated_at` | `TIMESTAMP` | — | No | `DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` | Fecha/hora UTC | Marca temporal de última actualización o resolución | No |
| `expense_proposals` | `created_by` | `CHAR` | 36 | No | Ref externa `02-auth-service` (`iam_db.users.id`), sin FK | UUID v4 (`ADMINISTRATOR`) | Usuario administrador que radicó la propuesta | Sí |
| `expense_proposals` | `updated_by` | `CHAR` | 36 | Sí | Ref externa `02-auth-service` (`iam_db.users.id`), sin FK | UUID v4 o `NULL` | Usuario que disparó la última actualización de estado | Sí |
| `expense_proposals` | `deleted_at` | `TIMESTAMP` | — | Sí | `DEFAULT NULL` | Fecha/hora UTC o `NULL` (activo) | Marca temporal de borrado lógico | No |
| `approvals` | `id` | `CHAR` | 36 | No | `PRIMARY KEY` | UUID v4 | Identificador único del voto emitido por un consejero | No |
| `approvals` | `expense_proposal_id` | `CHAR` | 36 | No | `fk_approvals_expense_proposals` → `expense_proposals(id)` `ON DELETE RESTRICT`, `uq_approvals_proposal_member` | UUID v4 | Propuesta de gasto extraordinario sobre la que se vota | No |
| `approvals` | `decided_by` | `CHAR` | 36 | No | `uq_approvals_proposal_member`; ref externa `02-auth-service`, sin FK | UUID v4 (`BOARD`) | Miembro de la Junta Directiva que emite el voto (`BR-15`) | Sí |
| `approvals` | `decision` | `VARCHAR` | 10 | No | `chk_approvals_decision` | `APPROVED`, `REJECTED` | Sentido inmutable del voto emitido | No |
| `approvals` | `comments` | `VARCHAR` | 500 | Sí | `NULL` permitido | Texto libre (hasta 500 caracteres) | Motivación o salvedad opcional del consejero (`HU-FIN-002`) | Sí |
| `approvals` | `decided_at` | `TIMESTAMP` | — | No | `DEFAULT CURRENT_TIMESTAMP` | Fecha/hora UTC | Instante exacto en que se registró el voto | No |
| `approvals` | `created_at` | `TIMESTAMP` | — | No | `DEFAULT CURRENT_TIMESTAMP` | Fecha/hora UTC | Marca temporal de inserción del voto | No |
| `approvals` | `updated_at` | `TIMESTAMP` | — | No | `DEFAULT CURRENT_TIMESTAMP` | Fecha/hora UTC (igual a `created_at`) | Marca temporal estándar (inmutable por política append-only) | No |
| `approvals` | `created_by` | `CHAR` | 36 | No | Ref externa `02-auth-service` (`iam_db.users.id`), sin FK | UUID v4 (`BOARD`) | Usuario autor del registro (coincide con `decided_by`) | Sí |
| `approvals` | `updated_by` | `CHAR` | 36 | Sí | `chk_approvals_immutable` (`updated_by IS NULL`) | `NULL` (append-only) | Columna de auditoría fijada en `NULL` por inmutabilidad | No |
| `approvals` | `deleted_at` | `TIMESTAMP` | — | Sí | `chk_approvals_immutable` (`deleted_at IS NULL`) | `NULL` (append-only) | Columna de borrado lógico fijada en `NULL` por inmutabilidad | No |
