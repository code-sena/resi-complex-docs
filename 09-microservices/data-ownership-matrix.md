# Matriz de propiedad de los datos — `resi-complex`

> **Archivo compartido de la Guía 1 (Artefacto D6).**  
> Según `ADR-004` (*Database per Service*), **cada entidad tiene exactamente un servicio dueño**.  
> Cada aprendiz agrega al final de la tabla **únicamente las filas de las entidades de su servicio** desde su rama `g1/<NN-servicio>-<usuario>`, indicando su usuario de GitHub en la última columna y sin borrar filas ajenas.

| Entidad | Servicio dueño | Otros que guardan copia | Cómo se sincroniza | Responsable |
|---|---|---|---|---|
| `Unit` (`units`) | `03-units-service` (`units_db`) | `06-billing-service`, `10-reports-service` (proyecciones de lectura); `04-people-service`, `05-maintenance-service`, `09-access-control-service` (solo `unit_id` lógico) | Eventos RabbitMQ (`units.unit.registered`, `units.unit.updated`) y consulta síncrona REST `GET /api/v1/units/{id}` | `@AlexandraVargass` |
| `CommercialEstablishment` (`commercial_establishments`) | `03-units-service` (`units_db`) | Ninguno (solo consulta por demanda para directorio y segmentación comercial) | Evento RabbitMQ (`units.commercial-establishment.registered`) y REST `GET /api/v1/units/{id}` | `@AlexandraVargass` |
| `Person` (`persons`) | `04-people-service` (`people_db`) | `02-auth-service`, `05-maintenance-service`, `06-billing-service` (solo `person_id` lógico; nunca copian PII completo) | Evento RabbitMQ (`people.person.registered`) y REST `GET /api/v1/persons/{id}` | `@AlexandraVargass` |
| `PersonPhone` (`person_phones`) | `04-people-service` (`people_db`) | Ninguno (dato personal de contacto custodiado exclusivamente por `04-people-service`) | Consulta bajo demanda REST `GET /api/v1/persons/{id}` con control de rol | `@AlexandraVargass` |
| `UnitOccupancy` (`unit_occupancies`) | `04-people-service` (`people_db`) | Ninguno (consultado en tiempo real para autorización `:own` `BR-07`) | Evento RabbitMQ (`people.occupancy.deactivated`) y REST `GET /api/v1/units/{unitId}/occupancies` | `@AlexandraVargass` |
| `Outbox` (`outbox`) | `03-units-service` (`units_db`) y `04-people-service` (`people_db`) *(cada servicio es dueño exclusivo de su propia tabla `outbox`)* | Ninguno (tabla interna de mensajería) | Worker local lee `PENDING` y publica al exchange `resicomplex.events` en RabbitMQ | `@AlexandraVargass` |
