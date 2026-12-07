# Matriz de propiedad de los datos — `resi-complex`

> **Archivo compartido de la Guía 1 (Artefacto D6).**  
> Según `ADR-004` (*Database per Service*), **cada entidad tiene exactamente un servicio dueño**.  
> Cada aprendiz agrega al final de la tabla **únicamente las filas de las entidades de su servicio** desde su rama `g1/<NN-servicio>-<usuario>`, indicando su usuario de GitHub en la última columna y sin borrar filas ajenas.

| Entidad | Servicio dueño | Otros que guardan copia | Cómo se sincroniza | Responsable |
|---|---|---|---|---|
| Cuenta de usuario (`users`) | `02-auth-service` | Ninguno (otros servicios solo almacenan `user_id` o `created_by` como referencia lógica) | Eventos RabbitMQ `UserRegistered` / `UserActivated` (`resicomplex.events`) y verificación JWT en `01-api-gateway` | `@Trujillo7915` |
| Rol RBAC (`roles`) | `02-auth-service` | Ninguno (`01-api-gateway` lee los roles desde los claims firmados del JWT) | API REST `GET /api/v1/roles` y claims JWT | `@Trujillo7915` |
| Permiso RBAC (`permissions`) | `02-auth-service` | Ninguno (los microservicios reciben permisos efectivos en cabecera `X-User-Permissions`) | API REST `GET /api/v1/roles` y propagación JWT vía `01-api-gateway` | `@Trujillo7915` |
| Asignación usuario-rol (`user_roles`) | `02-auth-service` | Ninguno | API REST `POST /api/v1/users/{id}/roles` y refresco de claims JWT | `@Trujillo7915` |
| Asignación rol-permiso (`role_permissions`) | `02-auth-service` | Ninguno | API REST `GET /api/v1/roles` (catálogo administrado por `02-auth-service`) | `@Trujillo7915` |
| Token de refresco (`refresh_tokens`) | `02-auth-service` | Ninguno (exclusivo de `iam_db`) | API REST `POST /api/v1/auth/refresh` y `POST /api/v1/auth/logout` | `@Trujillo7915` |
| Evento outbox IAM (`outbox`) | `02-auth-service` | Consumidores (`07-communications-service`, `10-reports-service`) registran `event_id` en su tabla local `processed_events` | *Transactional Outbox* → RabbitMQ Topic Exchange `resicomplex.events` (`ADR-005`) | `@Trujillo7915` |
