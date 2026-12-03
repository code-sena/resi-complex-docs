# Matriz de propiedad de los datos — `resi-complex`

> **Archivo compartido de la Guía 1 (Artefacto D6).**  
> Según `ADR-004` (*Database per Service*), **cada entidad tiene exactamente un servicio dueño**.  
> Cada aprendiz agrega al final de la tabla **únicamente las filas de las entidades de su servicio** desde su rama `g1/<NN-servicio>-<usuario>`, indicando su usuario de GitHub en la última columna y sin borrar filas ajenas.

| Entidad | Servicio dueño | Otros que guardan copia | Cómo se sincroniza | Responsable |
|---|---|---|---|---|
| `TariffConfig` (`tariff_configs`) | `06-billing-service` | Ninguno | Ninguna copia externa; consultada solo dentro de `billing_db` al generar cuotas | `@FelixJRbyte` |
| `AdministrationFee` (`administration_fees`) | `06-billing-service` | `08-reports-service` (proyección CQRS `pending_fees_view`); `03-units-service` (solo consulta síncrona de cartera para `BR-05`, sin copia persistida) | Eventos RabbitMQ `FeeGenerated` (`billing.fee.generated`) y `FeePaid` (`billing.fee.paid`) vía `outbox`; consulta REST `GET /api/v1/units/{unitId}/fees` | `@FelixJRbyte` |
| `Payment` (`payments`) | `06-billing-service` | Ninguno (resumen reflejado en `08-reports-service` a través de `FeePaid`) | Evento RabbitMQ `FeePaid` (`billing.fee.paid`) vía `outbox` al aprobar el comprobante | `@FelixJRbyte` |
| `ExpenseProposal` (`expense_proposals`) | `07-finance-service` | `08-reports-service` (proyección de gastos aprobados/rechazados); `05-communications-service` (notificación a Junta) | Eventos RabbitMQ `ExpenseProposalCreated`, `ExpenseProposalApproved`, `ExpenseProposalRejected` (`finance.expense.*`) vía `outbox` | `@FelixJRbyte` |
| `Approval` (`approvals`) | `07-finance-service` | Ninguno (solo los contadores agregados y la resolución final se propagan con la propuesta) | Eventos RabbitMQ `ExpenseProposalApproved` y `ExpenseProposalRejected` (`finance.expense.*`) vía `outbox` al alcanzar el quórum | `@FelixJRbyte` |
| `Outbox` (`outbox`) | `06-billing-service` y `07-finance-service` (una tabla independiente por cada base de datos) | Ninguno (tabla interna del patrón Transactional Outbox) | Relay interno hacia RabbitMQ (`resicomplex.events`, `ADR-005`) | `@FelixJRbyte` |
| `ProcessedEvents` (`processed_events`) | `06-billing-service` | Ninguno (tabla interna de control de idempotencia) | Inserción transaccional local al consumir eventos `UnitRegistered`, `UnitUpdated` y `PersonRegistered` desde RabbitMQ (`ADR-005`) | `@FelixJRbyte` |
