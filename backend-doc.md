# Finance API — Backend

API REST construida con **FastAPI** y **PostgreSQL** para la gestión de finanzas personales. Expone tres módulos principales montados bajo prefijos distintos:

| Módulo | Prefijo | Responsabilidad |
|--------|---------|-----------------|
| `auth` | `/auth` | Autenticación, sesiones y autorización |
| `api`  | `/api`  | CRUD de categorías y transacciones |
| `sync` | `/sync` | Sincronización offline-first con clientes móviles |

---

## Requisitos y puesta en marcha

### Requisitos

- Docker y Docker Compose
- Python 3.11+ (para desarrollo local sin Docker)

### Variables de entorno

Copiar `.env.example` a `.env` y completar los valores:

```env
DATABASE_URL=postgresql+asyncpg://postgres:postgres@db:5432/finance_db
DEVELOPMENT_MODE=True
CORS_ORIGINS="http://localhost:3000,http://127.0.0.1:3000"
SECRET_KEY=<your_secret_key>
ALGORITHM=HS256
ACCESS_TOKEN_EXPIRE_MINUTES=60
```

### Comandos útiles

```bash
make build          # Construir y levantar contenedores
make up             # Levantar contenedores
make down           # Detener contenedores
make migrate        # Aplicar migraciones Alembic
make permissions    # Crear permisos y grupo admin
make superuser      # Crear usuario administrador
```

La API queda disponible en `http://localhost:8000`. Documentación interactiva en `/docs`.

---

# Auth

## Decisiones técnicas

### Identificación por RUT

El usuario se identifica con su **RUT chileno** (formato `12345678-9`). El RUT actúa como `sub` del JWT y como campo `username` en el formulario OAuth2 de login. Se valida con la expresión regular `\d{8}-\d` al crear usuarios.

### Autenticación con JWT

- Librería: **PyJWT** con algoritmo configurable (`HS256` por defecto).
- El token se firma con `SECRET_KEY` y su expiración (`exp`) se toma del campo `expiration` del usuario en base de datos.
- Al hacer login, `expiration` se actualiza a `now + ACCESS_TOKEN_EXPIRE_MINUTES`.
- Al hacer logout, `expiration` se establece en el momento actual, invalidando el token aunque el JWT aún no haya expirado según su claim `exp`.

### Entrega dual del token

El endpoint de login devuelve el token en el **cuerpo de la respuesta** (`TokenSchema`) y además lo establece como **cookie HttpOnly** (`access_token`, `SameSite=Lax`). Los endpoints protegidos aceptan el token desde cualquiera de las dos fuentes:

1. Cookie `access_token`
2. Header `Authorization: Bearer <token>`

### Hash de contraseñas

Se usa **bcrypt** a través de `passlib`. Las contraseñas nunca se almacenan en texto plano.

### Autorización basada en permisos

El acceso a recursos de `api` y `sync` se controla con un sistema de **permisos** y **grupos**:

- Un usuario puede tener permisos asignados directamente.
- Un usuario puede pertenecer a grupos; los permisos del grupo se heredan.
- La dependencia `check_permission("nombre_permiso")` verifica ambas fuentes y responde `403 Forbidden` si no hay coincidencia.

Los permisos se crean mediante el script `create_permissions.py` y se asignan al grupo `admin`.

### Arquitectura interna

```
router → services → selectors
         ↓
       models / schemas
```

- **Router**: define endpoints HTTP.
- **Services**: lógica de negocio (autenticar, crear usuario, logout).
- **Selectors**: consultas a base de datos (lectura).
- **Dependencies**: extracción y validación del token, verificación de permisos.

---

## Modelos

### `User`

| Campo | Tipo | Descripción |
|-------|------|-------------|
| `id` | UUID | Identificador primario |
| `rut` | String (unique) | RUT del usuario, usado como identificador de login |
| `name` | String | Nombre completo |
| `password` | String | Hash bcrypt de la contraseña |
| `expiration` | DateTime (TZ) | Fecha de expiración de la sesión activa |
| `creation_date` | DateTime (TZ) | Fecha de creación del usuario |

Relaciones: `permissions`, `groups`, `categories`, `transactions`.

### `Permission`

| Campo | Tipo | Descripción |
|-------|------|-------------|
| `id` | UUID | Identificador primario |
| `name` | String (unique) | Nombre del permiso (ej. `create_category`) |

### `Group`

| Campo | Tipo | Descripción |
|-------|------|-------------|
| `id` | UUID | Identificador primario |
| `name` | String (unique) | Nombre del grupo (ej. `admin`) |

### Tablas de unión

- `user_permission`: asigna permisos directos a usuarios.
- `group_permission`: asigna permisos a grupos.
- `user_group`: asigna usuarios a grupos.

---

## Flujo de autenticación

```
Cliente                          Servidor
   │                                │
   │  POST /auth/token              │
   │  (username=rut, password)      │
   │ ─────────────────────────────► │
   │                                │ Verifica RUT + contraseña (bcrypt)
   │                                │ Actualiza user.expiration
   │                                │ Genera JWT con sub=rut, exp=expiration
   │  TokenSchema + cookie          │
   │ ◄───────────────────────────── │
   │                                │
   │  GET /api/category             │
   │  Cookie o Bearer token         │
   │ ─────────────────────────────► │
   │                                │ Decodifica JWT → obtiene RUT
   │                                │ Carga usuario con permisos y grupos
   │                                │ Verifica expiration >= now
   │                                │ Verifica permiso requerido
   │  Respuesta                     │
   │ ◄───────────────────────────── │
   │                                │
   │  POST /auth/logout             │
   │ ─────────────────────────────► │
   │                                │ Establece expiration = now
   │  204 + cookie eliminada        │
   │ ◄───────────────────────────── │
```

---

## Endpoints

### `POST /auth/token`

Inicia sesión y obtiene un token de acceso.

**Autenticación requerida:** No.

**Content-Type:** `application/x-www-form-urlencoded` (OAuth2 Password Flow).

**Body (form):**

| Campo | Tipo | Descripción |
|-------|------|-------------|
| `username` | string | RUT del usuario (ej. `12345678-9`) |
| `password` | string | Contraseña en texto plano |

**Respuesta `200 OK`:**

```json
{
  "access_token": "<jwt>",
  "token_type": "bearer",
  "user": {
    "id": "uuid",
    "rut": "12345678-9",
    "name": "Nombre Usuario",
    "creation_date": "2026-01-01T00:00:00Z",
    "expiration": "2026-01-01T01:00:00Z",
    "permissions": [{ "id": "uuid", "name": "create_category" }],
    "groups": [{ "id": "uuid", "name": "admin", "permissions": [...] }]
  }
}
```

Además, se establece la cookie `access_token` (HttpOnly, SameSite=Lax).

**Errores:**

| Código | Condición |
|--------|-----------|
| `401` | RUT o contraseña incorrectos |

---

### `POST /auth/logout`

Cierra la sesión del usuario autenticado invalidando su token.

**Autenticación requerida:** Sí (cookie o Bearer).

**Respuesta `204 No Content`:** Elimina la cookie `access_token`.

**Errores:**

| Código | Condición |
|--------|-----------|
| `401` | Token inválido, expirado o usuario no encontrado |

---

## Permisos disponibles

Creados por el script `create_permissions.py`:

| Permiso | Módulo |
|---------|--------|
| `create_category` | api |
| `get_categories` | api |
| `delete_category` | api |
| `update_category` | api |
| `create_transaction` | api |
| `get_transactions` | api |
| `delete_transaction` | api |
| `update_transaction` | api |
| `sync_pull` | sync |
| `sync_push` | sync |

---

# API

## Decisiones técnicas

### Soft delete

Las categorías y transacciones no se eliminan físicamente de la base de datos. Se marca `is_deleted = true` y se actualiza `updated_at`. Esto permite:

- Mantener historial para sincronización con clientes offline.
- Desvincular transacciones al eliminar una categoría (se establece `category_id = null`).

### Aislamiento por usuario

Todo recurso pertenece a un `user_id`. Los servicios verifican que el recurso solicitado corresponda al usuario autenticado antes de operar. Si no coincide, responden `404 Not Found` (no revelan la existencia del recurso de otro usuario).

### Unicidad de nombres de categoría

Existe un índice parcial en PostgreSQL que garantiza nombres únicos por usuario solo entre categorías activas:

```sql
UNIQUE (user_id, name) WHERE is_deleted = false
```

Al crear o renombrar una categoría, si ya existe otra activa con el mismo nombre, se responde `409 Conflict`.

### Timestamps y sincronización

Todos los recursos llevan `updated_at` con zona horaria UTC. Los schemas de creación y actualización reciben `updated_at` desde el cliente, lo que permite que el módulo `sync` resuelva conflictos por fecha.

### IDs generados por el cliente

Los schemas de creación (`CategoryCreateSchema`, `TransactionCreateSchema`) aceptan un `id` opcional (UUID). Esto permite que clientes offline generen IDs localmente antes de sincronizar.

### Arquitectura interna

```
router → services → selectors
         ↓
       models / schemas
```

- **Router**: endpoints HTTP con verificación de permisos.
- **Services**: lógica de negocio y escritura.
- **Selectors**: consultas de lectura filtradas por `is_deleted = false`.

---

## Modelos

### `Category`

| Campo | Tipo | Descripción |
|-------|------|-------------|
| `id` | UUID | Identificador primario |
| `user_id` | UUID (FK → user) | Propietario |
| `name` | String | Nombre de la categoría |
| `color` | String (nullable) | Color en formato hex (ej. `#FF5733`) |
| `icon` | String (nullable) | Identificador de icono |
| `updated_at` | DateTime (TZ) | Última modificación |
| `is_deleted` | Boolean | Marca de eliminación lógica |

### `Transaction` (`bank_transaction`)

| Campo | Tipo | Descripción |
|-------|------|-------------|
| `id` | UUID | Identificador primario |
| `user_id` | UUID (FK → user) | Propietario |
| `category_id` | UUID (FK → category, nullable) | Categoría asociada |
| `amount` | Float | Monto de la transacción |
| `timestamp` | DateTime (TZ) | Fecha/hora de la transacción |
| `description` | String | Descripción |
| `updated_at` | DateTime (TZ) | Última modificación |
| `is_deleted` | Boolean | Marca de eliminación lógica |

---

## Endpoints — Categorías

Todos requieren autenticación y el permiso indicado.

### `POST /api/category`

Crea una nueva categoría.

**Permiso:** `create_category`

**Body:**

```json
{
  "id": "uuid-opcional",
  "name": "Comida",
  "color": "#FF5733",
  "icon": "utensils",
  "is_deleted": false,
  "updated_at": "2026-06-10T12:00:00Z"
}
```

**Respuesta `201 Created`:** `CategorySchema`

**Errores:**

| Código | Condición |
|--------|-----------|
| `409` | Ya existe una categoría activa con ese nombre |
| `401` | No autenticado |
| `403` | Sin permiso |

---

### `GET /api/category`

Lista todas las categorías activas del usuario.

**Permiso:** `get_categories`

**Respuesta `200 OK`:** Array de `CategorySchema`

```json
[
  {
    "id": "uuid",
    "name": "Comida",
    "color": "#FF5733",
    "icon": "utensils",
    "is_deleted": false,
    "updated_at": "2026-06-10T12:00:00Z"
  }
]
```

---

### `PUT /api/category/{category_id}`

Actualiza una categoría existente.

**Permiso:** `update_category`

**Path param:** `category_id` (UUID)

**Body:**

```json
{
  "name": "Alimentación",
  "color": "#00FF00",
  "icon": "food",
  "updated_at": "2026-06-10T13:00:00Z"
}
```

**Respuesta `200 OK`:** `CategorySchema`

**Errores:**

| Código | Condición |
|--------|-----------|
| `404` | Categoría no encontrada o no pertenece al usuario |
| `409` | Otro categoría activa ya tiene ese nombre |

---

### `DELETE /api/category/{category_id}`

Elimina lógicamente una categoría. Las transacciones asociadas quedan con `category_id = null`.

**Permiso:** `delete_category`

**Path param:** `category_id` (UUID)

**Respuesta `200 OK`:** `CategorySchema` con `is_deleted: true`

**Errores:**

| Código | Condición |
|--------|-----------|
| `404` | Categoría no encontrada o no pertenece al usuario |

---

## Endpoints — Transacciones

### `POST /api/transaction`

Crea una nueva transacción.

**Permiso:** `create_transaction`

**Body:**

```json
{
  "id": "uuid-opcional",
  "amount": -15000.0,
  "timestamp": "2026-06-10T10:30:00Z",
  "description": "Almuerzo",
  "category_id": "uuid-categoria",
  "is_deleted": false,
  "updated_at": "2026-06-10T12:00:00Z"
}
```

**Respuesta `201 Created`:** `TransactionSchema`

```json
{
  "id": "uuid",
  "amount": -15000.0,
  "timestamp": "2026-06-10T10:30:00Z",
  "description": "Almuerzo",
  "is_deleted": false,
  "updated_at": "2026-06-10T12:00:00Z",
  "category": { "...CategorySchema..." }
}
```

**Errores:**

| Código | Condición |
|--------|-----------|
| `404` | `category_id` no existe o no pertenece al usuario |

---

### `GET /api/transaction`

Lista todas las transacciones activas del usuario, ordenadas por `timestamp` descendente.

**Permiso:** `get_transactions`

**Respuesta `200 OK`:** Array de `TransactionSchema`

---

### `PUT /api/transaction/{transaction_id}`

Actualiza una transacción existente.

**Permiso:** `update_transaction`

**Path param:** `transaction_id` (UUID)

**Body:**

```json
{
  "amount": -18000.0,
  "timestamp": "2026-06-10T10:30:00Z",
  "description": "Almuerzo actualizado",
  "category_id": "uuid-categoria",
  "updated_at": "2026-06-10T14:00:00Z"
}
```

**Respuesta `200 OK`:** `TransactionSchema`

**Errores:**

| Código | Condición |
|--------|-----------|
| `404` | Transacción o categoría no encontrada |

---

### `DELETE /api/transaction/{transaction_id}`

Elimina lógicamente una transacción (`is_deleted = true`).

**Permiso:** `delete_transaction`

**Path param:** `transaction_id` (UUID)

**Respuesta `200 OK`:** `TransactionSchema` con `is_deleted: true`

**Errores:**

| Código | Condición |
|--------|-----------|
| `404` | Transacción no encontrada o no pertenece al usuario |

---

# Sync

## Decisiones técnicas

### Propósito

El módulo `sync` está diseñado para clientes **offline-first** (aplicaciones móviles o web con almacenamiento local). Permite:

- **Pull**: obtener cambios del servidor desde la última sincronización.
- **Push**: enviar cambios locales al servidor en lote.

A diferencia del módulo `api`, aquí se incluyen registros con `is_deleted = true` para que el cliente pueda reflejar eliminaciones remotas.

### Resolución de conflictos: last-write-wins

Al hacer push, si un registro ya existe en el servidor, se compara `updated_at`:

- Si el payload del cliente tiene `updated_at` **más reciente**, se actualiza el registro del servidor.
- Si el registro del servidor es más reciente o igual, no se modifica.

Esto aplica tanto a categorías como a transacciones.

### Transaccionalidad del push

El push procesa todas las categorías y transacciones del payload. Si **algún** registro falla (error de validación, propietario incorrecto, categoría inexistente, etc.), se hace **rollback completo** de la operación y se devuelve `success: false` con las listas de IDs fallidos.

Solo se hace `commit` cuando todos los registros se procesan sin error.

### Validación de propiedad

Si un registro existe en el servidor pero pertenece a otro usuario, se lanza `403 Forbidden` (owner mismatch), lo que cuenta como fallo y provoca rollback.

### Normalización de fechas

Los schemas de sync normalizan todos los timestamps a UTC mediante el validador `to_utc`, aceptando fechas con o sin zona horaria.

### Diferencias con el módulo API

| Aspecto | API | Sync |
|---------|-----|------|
| Eliminaciones | Soft delete vía DELETE | Incluye `is_deleted` en el payload |
| Conflictos | No aplica (operación directa) | Last-write-wins por `updated_at` |
| Alcance | Una entidad por request | Lote de categorías + transacciones |
| Registros eliminados | Excluidos de GET | Incluidos en pull y push |

---

## Schemas

### `CategorySyncSchema`

```json
{
  "id": "uuid",
  "name": "Comida",
  "color": "#FF5733",
  "icon": "utensils",
  "is_deleted": false,
  "updated_at": "2026-06-10T12:00:00Z"
}
```

### `TransactionSyncSchema`

```json
{
  "id": "uuid",
  "amount": -15000.0,
  "category_id": "uuid-categoria",
  "timestamp": "2026-06-10T10:30:00Z",
  "description": "Almuerzo",
  "is_deleted": false,
  "updated_at": "2026-06-10T12:00:00Z"
}
```

### `SyncPushPayload`

```json
{
  "categories": [ "...CategorySyncSchema..." ],
  "transactions": [ "...TransactionSyncSchema..." ]
}
```

### `SyncPullResponse`

```json
{
  "categories": [ "...CategorySyncSchema..." ],
  "transactions": [ "...TransactionSyncSchema..." ],
  "server_timestamp": "2026-06-10T15:00:00Z"
}
```

### `SyncPushResponse`

```json
{
  "success": true,
  "synced_at": "2026-06-10T15:00:00Z",
  "category_fails": [],
  "transaction_fails": []
}
```

---

## Flujo de sincronización recomendado

```
Cliente                                    Servidor
   │                                           │
   │  1. POST /sync/push (cambios locales)     │
   │ ─────────────────────────────────────────►│
   │                                           │ Procesa lote, resuelve conflictos
   │  SyncPushResponse (success/fails)         │
   │ ◄─────────────────────────────────────────│
   │                                           │
   │  2. GET /sync/pull?last_sync=<timestamp>   │
   │ ─────────────────────────────────────────►│
   │                                           │ Devuelve cambios con updated_at > last_sync
   │  SyncPullResponse + server_timestamp      │
   │ ◄─────────────────────────────────────────│
   │                                           │
   │  3. Guardar server_timestamp como          │
   │     last_sync para la próxima pull        │
```

---

## Endpoints

### `GET /sync/pull`

Obtiene categorías y transacciones modificadas desde la última sincronización.

**Permiso:** `sync_pull`

**Autenticación requerida:** Sí.

**Query params:**

| Param | Tipo | Requerido | Descripción |
|-------|------|-----------|-------------|
| `last_sync` | datetime (ISO 8601) | Sí | Timestamp de la última sincronización exitosa |

**Respuesta `200 OK`:** `SyncPullResponse`

Incluye registros con `updated_at > last_sync`, **incluyendo eliminados** (`is_deleted = true`).

**Errores:**

| Código | Condición |
|--------|-----------|
| `400` | Parámetro `last_sync` no proporcionado |
| `401` | No autenticado |
| `403` | Sin permiso `sync_pull` |

**Ejemplo:**

```
GET /sync/pull?last_sync=2026-06-10T12:00:00Z
```

---

### `POST /sync/push`

Envía un lote de cambios locales al servidor.

**Permiso:** `sync_push`

**Autenticación requerida:** Sí.

**Body:** `SyncPushPayload`

**Lógica por registro:**

1. Si el ID **no existe** en el servidor → se crea.
2. Si el ID **existe** y pertenece al usuario:
   - Si `payload.updated_at > server.updated_at` → se actualiza.
   - Si no → se ignora (el servidor tiene la versión más reciente).
3. Si el ID **existe** pero pertenece a otro usuario → fallo (`403`), rollback total.

**Respuesta `200 OK`:** `SyncPushResponse`

- `success: true` — todos los registros se procesaron correctamente.
- `success: false` — al menos un registro falló; ningún cambio se persistió. Revisar `category_fails` y `transaction_fails`.

**Errores:**

| Código | Condición |
|--------|-----------|
| `401` | No autenticado |
| `403` | Sin permiso `sync_push` |

**Ejemplo:**

```json
POST /sync/push

{
  "categories": [
    {
      "id": "a1b2c3d4-...",
      "name": "Transporte",
      "color": "#0000FF",
      "icon": "car",
      "is_deleted": false,
      "updated_at": "2026-06-10T14:30:00Z"
    }
  ],
  "transactions": [
    {
      "id": "e5f6g7h8-...",
      "amount": -5000.0,
      "category_id": "a1b2c3d4-...",
      "timestamp": "2026-06-10T09:00:00Z",
      "description": "Metro",
      "is_deleted": false,
      "updated_at": "2026-06-10T14:30:00Z"
    }
  ]
}
```
