# Modelo de Datos — `07-finance-service` (`finance_approval_db`)

> **Guía 1 (RAP 593101)** · Ficha `3239188` · Proyecto `resi-complex`  
> **Responsable:** `@FelixJRbyte` · **Rama:** `g1/06-billing-service-FelixJRbyte` · **PR:** `#28`  
> **Base de datos dedicada:** `finance_approval_db` *(alias local de Fase 1: `finance_db`, configurable vía `DB_URL`)*  
> **Motor:** MySQL 8.0 (`ENGINE=InnoDB`, `DEFAULT CHARSET=utf8mb4`, `COLLATE=utf8mb4_unicode_ci`)  
> **Documentos completos de la entrega unificada (`06-billing-service` + `07-finance-service`):**
> - Modelo conceptual, lógico, convenciones (`D2`) y motor (`D3`): [`06-billing-service/data-model.md`](../06-billing-service/data-model.md)
> - Normalización `0FN → 3FN` (`M3`, incluye caso `expense_proposals` / `approvals`): [`06-billing-service/normalization.md`](../06-billing-service/normalization.md)
> - Políticas de seguridad, matriz de roles y Ley 1581 (`D4`, `D5`): [`06-billing-service/data-security.md`](../06-billing-service/data-security.md)

---

## 1. Diagrama Lógico Relacional (`finance_approval_db`)

```mermaid
erDiagram
    expense_proposals ||--o{ approvals : "fk_approvals_expense_proposals"

    expense_proposals {
        char36 id PK
        varchar150 title
        text description
        decimal12_2 amount
        date voting_deadline
        int required_votes
        int approvals_count
        int rejections_count
        varchar20 status
        timestamp created_at
        timestamp updated_at
        char36 created_by "ref 02-auth-service, sin FK"
        char36 updated_by "ref 02-auth-service, sin FK"
        timestamp deleted_at
    }
    approvals {
        char36 id PK
        char36 expense_proposal_id FK,UK
        char36 decided_by UK "ref 02-auth-service, sin FK"
        varchar10 decision
        varchar500 comments
        timestamp decided_at
        timestamp created_at
        timestamp updated_at
        char36 created_by "ref 02-auth-service, sin FK"
        char36 updated_by "CHECK IS NULL append-only"
        timestamp deleted_at "CHECK IS NULL append-only"
    }
    outbox {
        char36 id PK
        char36 event_id UK
        varchar100 event_type
        varchar100 aggregate_type
        char36 aggregate_id
        json payload
        varchar150 routing_key
        varchar20 status
        int retry_count
        datetime3 processed_at
        text error_message
        datetime3 created_at
        datetime3 updated_at
        char36 created_by "ref 02-auth-service, sin FK"
        char36 updated_by "ref 02-auth-service, sin FK"
        datetime3 deleted_at
    }
```

---

## 2. Especificación DDL MySQL 8.0

### Tabla: `expense_proposals`

Almacena las propuestas de gastos extraordinarios radicadas por el Administrador para aprobación de la Junta Directiva (`FR17`, `HU-FIN-001`, `BR-15`).

```sql
CREATE TABLE expense_proposals (
  id               CHAR(36)      NOT NULL,
  title            VARCHAR(150)  NOT NULL,
  description      TEXT          NOT NULL,
  amount           DECIMAL(12,2) NOT NULL,
  voting_deadline  DATE          NOT NULL,
  required_votes   INT           NOT NULL DEFAULT 3,
  approvals_count  INT           NOT NULL DEFAULT 0,
  rejections_count INT           NOT NULL DEFAULT 0,
  status           VARCHAR(20)   NOT NULL DEFAULT 'UNDER_REVIEW',

  created_at       TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at       TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  created_by       CHAR(36)      NOT NULL,  -- Ref externa → 02-auth-service (iam_db.users.id), sin FK
  updated_by       CHAR(36)      NULL,      -- Ref externa → 02-auth-service (iam_db.users.id), sin FK
  deleted_at       TIMESTAMP     NULL,

  PRIMARY KEY (id),
  CONSTRAINT chk_expense_proposals_amount CHECK (amount > 0),
  CONSTRAINT chk_expense_proposals_quorum CHECK (required_votes > 0),
  CONSTRAINT chk_expense_proposals_counts CHECK (approvals_count >= 0 AND rejections_count >= 0),
  CONSTRAINT chk_expense_proposals_status CHECK (status IN ('UNDER_REVIEW', 'APPROVED', 'REJECTED')),

  INDEX idx_expense_proposals_status_deadline (status, voting_deadline),
  INDEX idx_expense_proposals_created_by (created_by),
  INDEX idx_expense_proposals_deleted_at (deleted_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
```

### Tabla: `approvals`

Registro inmutable (append-only) de votos de los miembros de la Junta Directiva (`FR18`, `HU-FIN-002`, `BR-15`, `AGGR-INV-002`). Resuelve la relación N:M entre propuestas y consejeros garantizando un único voto por miembro en cada propuesta (`uq_approvals_proposal_member`).

```sql
CREATE TABLE approvals (
  id                  CHAR(36)     NOT NULL,
  expense_proposal_id CHAR(36)     NOT NULL,
  decided_by          CHAR(36)     NOT NULL,  -- Ref externa → 02-auth-service (iam_db.users.id), sin FK
  decision            VARCHAR(10)  NOT NULL,
  comments            VARCHAR(500) NULL,
  decided_at          TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,

  created_at          TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at          TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by          CHAR(36)     NOT NULL,  -- Ref externa → 02-auth-service (iam_db.users.id), sin FK
  updated_by          CHAR(36)     NULL,
  deleted_at          TIMESTAMP    NULL,

  PRIMARY KEY (id),
  CONSTRAINT fk_approvals_expense_proposals FOREIGN KEY (expense_proposal_id)
    REFERENCES expense_proposals(id) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT uq_approvals_proposal_member UNIQUE (expense_proposal_id, decided_by),
  CONSTRAINT chk_approvals_decision CHECK (decision IN ('APPROVED', 'REJECTED')),
  CONSTRAINT chk_approvals_immutable CHECK (updated_by IS NULL AND deleted_at IS NULL),

  INDEX idx_approvals_expense_proposal_id (expense_proposal_id),
  INDEX idx_approvals_decided_by (decided_by),
  INDEX idx_approvals_deleted_at (deleted_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
```

### Tabla: `outbox`

Tabla transaccional para garantizar la publicación at-least-once de `ExpenseProposalCreated`, `ExpenseProposalApproved` y `ExpenseProposalRejected` hacia RabbitMQ (`ADR-005`).

```sql
CREATE TABLE outbox (
  id             CHAR(36)     NOT NULL,
  event_id       CHAR(36)     NOT NULL,
  event_type     VARCHAR(100) NOT NULL,
  aggregate_type VARCHAR(100) NOT NULL,
  aggregate_id   CHAR(36)     NOT NULL,
  payload        JSON         NOT NULL,
  routing_key    VARCHAR(150) NOT NULL,
  status         VARCHAR(20)  NOT NULL DEFAULT 'PENDING',
  retry_count    INT          NOT NULL DEFAULT 0,
  processed_at   DATETIME(3)  NULL,
  error_message  TEXT         NULL,

  created_at     DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updated_at     DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  created_by     CHAR(36)     NULL,  -- Ref externa → 02-auth-service (iam_db.users.id), sin FK
  updated_by     CHAR(36)     NULL,  -- Ref externa → 02-auth-service (iam_db.users.id), sin FK
  deleted_at     DATETIME(3)  NULL,

  PRIMARY KEY (id),
  CONSTRAINT uq_outbox_event_id UNIQUE (event_id),
  CONSTRAINT chk_outbox_status CHECK (status IN ('PENDING', 'PUBLISHED', 'FAILED')),
  CONSTRAINT chk_outbox_retry_count CHECK (retry_count >= 0),

  INDEX idx_outbox_status_created_at (status, created_at),
  INDEX idx_outbox_aggregate_id (aggregate_id),
  INDEX idx_outbox_deleted_at (deleted_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
```

---

## 3. Decisiones clave de modelado

1. **Inmutabilidad legal de votaciones (`approvals`):** Las columnas estándar de auditoría (`updated_by`, `deleted_at`) se mantienen por conformidad con la regla `R6` del equipo, pero `chk_approvals_immutable` (`updated_by IS NULL AND deleted_at IS NULL`) junto con la revocación de `UPDATE` y `DELETE` al usuario de aplicación garantizan el carácter append-only exigido por `BR-15` y `AGGR-INV-002`.
2. **Un voto por consejero (`uq_approvals_proposal_member`):** Impide votos duplicados a nivel de motor de base de datos, incluso bajo peticiones concurrentes.
3. **Resolución por quórum (`required_votes` y `voting_deadline`):** Los contadores `approvals_count` y `rejections_count` se actualizan dentro de la misma transacción ACID que el `INSERT` en `approvals` y disparan la transición terminal (`APPROVED` o `REJECTED`) junto con el evento correspondiente en `outbox`.
4. **Aislamiento de referencias externas (`ADR-004`):** `created_by`, `updated_by` y `decided_by` referencian usuarios de `02-auth-service` (`iam_db.users.id`) sin `FOREIGN KEY` SQL, validados a partir del JWT firmado (`ADR-006`).
