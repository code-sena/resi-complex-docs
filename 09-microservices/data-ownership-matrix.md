# Matriz de propiedad de los datos — `resi-complex`

> **Archivo compartido de la Guía 1 (Artefacto D6).**  
> Según `ADR-004` (*Database per Service*), **cada entidad tiene exactamente un servicio dueño**.  
> Cada aprendiz agrega al final de la tabla **únicamente las filas de las entidades de su servicio** desde su rama `g1/<NN-servicio>-<usuario>`, indicando su usuario de GitHub en la última columna y sin borrar filas ajenas.

| Entidad | Servicio dueño | Otros que guardan copia | Cómo se sincroniza | Responsable |
|---|---|---|---|---|
| `Visit` (`visits`) | `09-access-control-service` | `10-reports-service` (métricas agregadas) | Eventos RabbitMQ `access.visit.registered` y `access.visit.ended` | `@julianlp-hub` |
| `VisitorVehicle` (`visitor_vehicles`) | `09-access-control-service` | Ninguno (solo lectura vía API REST) | Consulta síncrona `GET /api/v1/visits/active` a través de `01-api-gateway` | `@julianlp-hub` |
| `VisitorPreauthorization` (`visitor_preauthorizations`) | `09-access-control-service` | Ninguno (consulta por API REST) | API REST `09-access-control-service` con validación `:own` contra `04-people-service` | `@julianlp-hub` |
| `AccessZone` (`access_zones`) | `09-access-control-service` | Ninguno | Catálogo interno administrado únicamente por `09-access-control-service` | `@julianlp-hub` |
| `VisitAccessZone` (`visit_access_zones`) | `09-access-control-service` | Ninguno | Tabla asociativa interna de `09-access-control-service` | `@julianlp-hub` |
| `Correspondence` (`correspondence`) | `09-access-control-service` | `08-communications-service` (notificación al residente), `10-reports-service` (métricas de entrega) | Eventos RabbitMQ `access.correspondence.received` y `access.correspondence.delivered` | `@julianlp-hub` |
