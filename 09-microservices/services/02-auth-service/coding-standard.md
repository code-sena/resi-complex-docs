# Estándar de Codificación — `02-auth-service` (`iam-service`)

> **Responsable:** `@Trujillo7915` · **Ficha:** `3239188` · **Guía 2 (RAP 593106 — Artefacto C6)**  
> **Stack cubierto:** Java 25 + Spring Boot 4.0.8 (coherente con `_stacks/java-spring.md` y C3) y SQL MySQL 8.0 (`06-data/modeling-conventions.md`).  
> Este estándar se aplica al **100 %** de los scripts `V1__` a `V4__` y `pruebas.sql` del Producto 2.

---

## 1. Reglas de nombrado en Java 25 / Spring Boot

| Elemento | Regla de nombrado | Ejemplo correcto | Ejemplo incorrecto |
|---|---|---|---|
| **Paquetes** | Minúsculas, sin guiones bajos ni mayúsculas, organizados por capa/dominio | `com.resicomplex.iam.application.service` | `com.ResiComplex.IAM.Service_Layer` |
| **Clases, interfaces y records** | `PascalCase`, sustantivo descriptivo en singular | `RefreshTokenService`, `UserAccount`, `AuthTokenResponse` | `refresh_token_service`, `Users`, `authDTO` |
| **Métodos** | `camelCase`, comenzando con verbo en infinitivo claro | `rotateRefreshToken()`, `lockAccountAfterFailures()` | `RotateToken()`, `token()`, `doStuff()` |
| **Atributos y variables locales** | `camelCase`, nombre descriptivo sin abreviaturas opacas; booleanos con prefijo `is`/`has`/`can` | `failedAttempts`, `lockedUntil`, `isEmailVerified` | `fa`, `lck_dt`, `EmailVerified` |
| **Constantes (`static final`)** | `UPPER_SNAKE_CASE` | `MAX_FAILED_LOGIN_ATTEMPTS = 5`, `LOCKOUT_MINUTES = 15` | `maxFailedAttempts`, `Max_Attempts` |
| **Enums y valores de dominio** | Nombre en `PascalCase`; constantes en `UPPER_SNAKE_CASE` alineadas con `CHECK` SQL | `UserStatus.PENDING_ACTIVATION`, `RoleCode.SECURITY_GUARD` | `userStatus.pendingActivation` |

---

## 2. Reglas de nombrado en base de datos (MySQL 8.0)

| Elemento | Regla de nombrado | Ejemplo correcto | Ejemplo incorrecto |
|---|---|---|---|
| **Esquema / base de datos** | `snake_case` terminado en `_db` | `iam_db` | `IamDB`, `db-auth` |
| **Tablas** | `snake_case`, en **plural**, sin prefijos (`tbl_`) ni acentos | `users`, `user_roles`, `refresh_tokens` | `tblUsers`, `RefreshToken`, `rol` |
| **Campos / columnas** | `snake_case`, descriptivos; FK como `<entidad_singular>_id`; fechas UTC terminadas en `_at` o `_until` | `user_id`, `password_hash`, `locked_until`, `deleted_at` | `idUser`, `pwdHsh`, `fechaBloqueo` |
| **Llave primaria (PK)** | `pk_<tabla>` sobre `id CHAR(36)` (o llave compuesta en tablas N:M) | `CONSTRAINT pk_users PRIMARY KEY (id)` | `PRIMARY KEY (id)` sin política de nombrado |
| **Llave foránea (FK)** | `fk_<tabla>_<referenciada>` a nivel de tabla con `ON DELETE` explícito; cero FKs entre servicios | `CONSTRAINT fk_refresh_tokens_users FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE` | `user_id CHAR(36) REFERENCES users(id)` (inline ignorado por InnoDB) |
| **Restricciones `UNIQUE` y `CHECK`** | `uq_<tabla>_<columna(s)>` y `chk_<tabla>_<regla>` | `uq_users_email`, `chk_users_failed_attempts` | `users_chk_1` (nombre automático) |
| **Índices** | `idx_<tabla>_<columna(s)>` | `idx_refresh_tokens_family_revoked` | `indice1`, `my_idx` |
| **Vistas, funciones y disparadores** | `v_<proposito>`, `fn_<accion>`, `trg_<tabla>_<momento>` | `v_active_user_roles`, `fn_count_active_sessions`, `trg_users_auto_lock_before_update` | `vista1`, `funcion_sesiones`, `triggerA` |
| **Roles de base de datos** | `<servicio>_<perfil>_role` en `snake_case` | `iam_app_role`, `iam_audit_readonly_role` | `AdminRole`, `rol1` |

---

## 3. Formato, indentación y longitud de línea

| Regla | Estándar obligatorio | Ejemplo correcto | Ejemplo incorrecto |
|---|---|---|---|
| **Indentación** | **4 espacios** en Java y en bloques SQL (`CREATE TABLE`, `ALTER TABLE`, cuerpo de triggers/funciones); **prohibidos los tabuladores** (`\t`). | `    email VARCHAR(255) NOT NULL,` | `\temail VARCHAR(255) NOT NULL,` |
| **Longitud máxima de línea** | Máximo **100 caracteres** por línea (excepciones puntuales solo para hashes de semilla o URLs largas). | Sentencias SQL divididas en múltiples líneas legibles | Una instrucción `CREATE TABLE` completa en una línea de 450 caracteres |
| **Estilo SQL** | Palabras reservadas SQL en **MAYÚSCULAS** (`CREATE TABLE`, `ALTER TABLE`, `CONSTRAINT`, `SELECT`, `WHERE`); una columna o restricción por línea. | `SELECT u.id, r.code\nFROM iam_db.users u;` | `select u.id,r.code from iam_db.users u;` |
| **Migraciones inmutables** | Archivos `V<n>__<descripcion>.sql` con `ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci`. | `V1__create_schema.sql` | `schema_final_v2_editado.sql` |

---

## 4. Documentación del código y scripts SQL

| Ámbito | Regla obligatoria | Ejemplo correcto | Ejemplo incorrecto |
|---|---|---|---|
| **Clases y métodos públicos Java (Javadoc)** | Toda clase de servicio/dominio y método público incluye bloque Javadoc indicando propósito, `@param`, `@return` y `@throws` cuando aplique. | `/**\n * Rota un refresh token y revoca la familia ante reuso.\n * @param rawToken token opaco recibido del cliente\n * @return nuevo par de tokens emitidos\n * @throws TokenReuseDetectedException si el token ya fue rotado\n */` | `// rota token` o método público crítico sin Javadoc |
| **Encabezado de migraciones SQL** | Cada script `V1__`–`V4__` abre con comentario de archivo, servicio, propósito y alcance. | `-- V2__constraints_indexes.sql\n-- Servicio: 02-auth-service (iam_db)\n-- Agrega FKs internas, CHECK, UNIQUE, indices, vistas, funcion y triggers.` | Script que arranca directo en `CREATE TABLE` sin contexto |
| **Reglas de negocio en SQL** | Cada restricción `CHECK`, `UNIQUE`, vista o disparador lleva un comentario citando la regla de negocio (`BR-01`, `BR-02`, `BR-03`, `ADR-004`–`006`). | `-- BR-02: contador de intentos fallidos acotado entre 0 y 10` | `CHECK (failed_attempts >= 0)` sin explicar qué regla protege |
| **Seguridad en código y configuración** | Prohibido registrar contraseñas, `password_hash`, `token_hash` o `JWT_SECRET` en logs o archivos versionados; siempre variables de entorno y consultas parametrizadas. | `log.info("Login fallido para userId={}", userId);` | `log.info("Login fallido: " + email + " pass=" + rawPassword);` |
