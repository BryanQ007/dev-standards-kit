# Arquitectura de referencia

> Independiente de la tecnología. **Con qué se implementa cada pieza se declara en [stack.md](stack.md)** (frameworks, lenguajes, base, carpetas, comandos y equivalencias de patrones).

## 1. Visión general

```text
 Navegador / app
    │
    ▼
 <frontend> ─────────────────────────────── proveedor de Auth (sesión, token)
    │  cliente HTTP único + token del usuario
    ▼
 <backend>  (API: capas router → service → repository → DAO)
    │  acceso a datos con la identidad del usuario · credenciales de sistema solo en tareas de sistema
    ▼
 Base de datos relacional: aislamiento por organización, catálogos, históricos por trigger, funciones atómicas
    ▲
    └── integraciones: pagos · mensajería · firma · IA · almacenamiento (puertos + adaptadores)
```

Las tecnologías concretas de cada caja están en [stack.md §1](stack.md).

### Repositorio

```text
<proyecto>/
├─ docs/               documentación compartida (contexto, reglas, flujos, specs, decisiones, plan)
│  └─ standards/       estas normas + stack.md
├─ <frontend>/         app cliente
├─ <backend>/          API (puede vivir en su propio repo)
├─ CLAUDE.md · AGENTS.md · .cursor/ · .github/ …   puentes por herramienta → docs/standards/
└─ Dockerfile por pieza y compose por entorno (containers.md)
```

Frontend y backend se comunican **solo** por el contrato HTTP (§4). El tipo de los datos del frontend se genera desde la especificación del API (OpenAPI u otra) cuando el stack lo permite.

Dentro de cada app, los módulos se hablan solo por su entrada pública y sin ciclos ([code-design.md §3](code-design.md)).

## 2. Backend

Estructura por módulo de negocio (los nombres de archivo según [stack.md §3](stack.md)):

```text
core/                      configuración (una instancia), seguridad (token), errores, envelope de respuesta
db/                        clientes de datos: de sistema (uno por proceso) y de usuario (uno por petición)
shared/                    DAO base, repository base, contexto de organización, permisos, listados
modules/<modulo>/          DTOs · DAO · repository · service · router/controller
integrations/<capacidad>/  puerto (interfaz) · adaptadores · fábrica por configuración
migraciones · seeders · scripts · tests (unitarios + integración)
```

**Flujo de una petición:** `router → service → repository → DAO → base`. Qué hace y qué no hace cada capa, cuándo partir el service en handlers por caso de uso y dónde van las transacciones: [backend.md §3](backend.md).

## 3. Patrones y SOLID

| Patrón | Para qué |
|---|---|
| Singleton | Configuración y cliente de sistema: uno por proceso |
| Factory | Un cliente de datos por petición con la identidad del usuario |
| DAO / Repository | Aislar el acceso a tablas y exponer agregados |
| Dependency Injection | Services y repositories reciben sus dependencias; nadie las crea |
| DTO | Contratos de entrada/salida separados de las filas |
| Strategy + Adapter + Factory | Proveedores intercambiables por configuración |
| App Factory | App configurable y testeable |
| Reglas puras + coordinadores | Reglas que se prueban sin fakes; services y hooks que solo coordinan ([code-design.md §2](code-design.md)) |
| Handler por caso de uso | Una operación por clase cuando el service crece ([backend.md §3.1](backend.md)) |
| Unit of Work | Una transacción que abarca varios agregados, sin SQL en el service ([backend.md §3.2](backend.md)) |
| Container / Presentational | Frontend: lógica en un hook/composable/servicio, vista sin estado |
| Service layer + Facade | Frontend: services por feature sobre un único cliente HTTP |

- **S:** DAO, Repository, Service (o handlers), reglas puras y Router separados.
- **O:** un proveedor nuevo es un Adapter nuevo; los services no cambian.
- **L:** todos los adapters de un Port son intercambiables.
- **I:** Ports pequeños por capacidad (`PaymentGateway`, `MessageSender`, `FileStoragePort`…).
- **D:** los services dependen de abstracciones inyectadas.

## 4. Contrato HTTP

- Toda respuesta: `{ "data": T | null, "error": { "code", "message", "details"? } | null }`.
- Errores de dominio → HTTP: NotFound 404 · Conflict 409 · Forbidden 403 · Validation 400/422 · Unauthorized 401.
- El `code` es estable y en `snake_case` (`reason_required`, `duplicate_document`): el cliente decide por él, no por el texto.
- Rutas versionadas (`/api/v1/<recurso>`), recursos en plural y kebab-case.
- El cliente web llama al API en su mismo origen (proxy o reenvío) siempre que el stack lo permita: sin IPs fijas ni CORS por entorno.

### 4.1 Límite de peticiones

Lo que se puede abusar tiene un límite por IP **y** por cuenta, o por enlace:
- iniciar sesión, registrarse y recuperar la contraseña;
- los enlaces públicos y sus códigos ([security.md §6](security.md));
- lo que manda mensajes, sube archivos o exporta datos.

Reglas:
- **Cuando se supera:** 429 `rate_limited`, con la cabecera `Retry-After`.
- **Iniciar sesión** responde lo mismo exista o no la cuenta, y espera más con cada intento fallido.
- **La IP real** se toma de la cabecera del proxy **solo** si el proxy es de confianza. Si no, cualquiera la falsifica.
- **Los contadores** viven en la base o en Redis ([§7.1](#71-notificaciones-y-eventos-cuándo-hace-falta-un-broker-o-redis)), nunca en la memoria de un proceso: con dos instancias, el límite se duplica.
- **Los valores** de cada límite están en la configuración, no en el código.

### 4.2 Edición simultánea

Si dos personas editan el mismo registro, el segundo guardado no pisa en silencio al primero:
1. **La tabla:** las tablas que se editan desde pantallas tienen `row_version` (entero), que sube con cada cambio.
2. **Al guardar:** la pantalla manda la versión que leyó, y el DAO actualiza solo si coincide (`… where id = :id and organization_id = :org and row_version = :version`).
3. **Si no coincide**, responde 409 `stale_record`. La pantalla avisa "otra persona lo cambió" y ofrece recargar, sin perder lo que se escribió.

Los cambios de estado ya están protegidos por la tabla de transiciones ([database.md §6](database.md)), pero también llevan `row_version`.

### 4.3 Repetir una petición sin duplicar

Un doble clic o un reintento por mala conexión no puede crear dos cobros, dos envíos ni dos documentos:
1. **La cabecera:** el `POST` que crea algo con efecto afuera o que confirma un documento acepta `Idempotency-Key`. La genera el cliente, una por intento del usuario.
2. **La base:** guarda la clave con la organización y la respuesta. Si la clave se repite, se devuelve la misma respuesta, sin volver a ejecutar.
3. **Si la clave se repite con otro contenido:** 409 `idempotency_key_reused`.
4. **La pantalla:** deshabilita el botón mientras espera. Ayuda, pero no reemplaza a la clave.

### 4.4 Fechas y horas

| Qué es | En la base | En la API | Ejemplo |
|---|---|---|---|
| Un momento (cuándo pasó algo) | `timestamptz`, en UTC | ISO 8601 con zona: `2026-12-18T13:05:00Z` | creado, firmado, enviado |
| Un día del calendario | `date`, sin zona | `2026-12-18` | vencimiento, período, fecha de un documento |

- **Nunca** `timestamp` sin zona para un momento, ni un momento para un día: el vencimiento de "el 18" no puede pasar al 17 por la zona horaria de quien mira.
- **"Hoy" depende de la organización.** Cada organización tiene su zona horaria IANA (p. ej. `America/Argentina/Buenos_Aires`):
  - con ella se calculan "vence hoy", los cierres y los reportes por día;
  - el cálculo lo hace el backend, nunca con la zona del servidor;
  - los servidores, la base y los contenedores están en UTC.
- **El frontend** muestra los momentos en la zona de la organización, con los formateadores compartidos ([frontend.md](frontend.md)). Un `date` se maneja como texto o con una función de fecha sin hora: `new Date("2026-12-18")` lo toma como medianoche UTC, que en América ya es el día anterior.
- **Los tests no dependen del reloj:** la hora actual entra como dependencia (un reloj inyectable) y hay casos cerca de la medianoche.

## 5. Seguridad multi-tenant

1. El backend valida el token con las claves públicas del proveedor de Auth.
2. Resuelve `usuario → perfil → organización` (contexto de la petición).
3. Si la base tiene RLS, los accesos de usuario usan su propia identidad: la base es la segunda barrera.
4. Todo DAO filtra por organización; ningún acceso solo por `id`. Sin RLS, este filtro es la única barrera y se cubre con tests de aislamiento.
5. Las credenciales de sistema solo se usan en tareas de sistema y nunca salen del backend.

## 6. Capa de gestión transversal

Lo que todo registro de negocio tiene "de fábrica":

| Capacidad | Dónde se garantiza |
|---|---|
| Actividad (antes → después, quién, cuándo, motivo) | Trigger de auditoría en la base (o, si el stack no lo permite, un único punto del DAO base) |
| Histórico de estados | Trigger por tabla de estado |
| Código de referencia legible (`ABC-2026-0001`) | Trigger + contador con bloqueo de fila |
| Documentos confirmados inalterables | Trigger que rechaza `update` |
| Permisos por acción y motivo obligatorio en acciones críticas | Guardia común en el backend + catálogo de acciones |
| Listados paginados, ordenados y filtrados | Contrato común backend + tabla de datos común en el frontend |

## 7. Integraciones

- Cada capacidad externa es un **Port** con uno o más **Adapters**; la elección es por configuración.
- Las credenciales de proveedores van solo en variables de entorno del backend.
- Un adaptador "de prueba" permite desarrollar sin el proveedor real.
- **La configuración:** una variable por capacidad (y por canal, si hay varios), con valor por defecto `none`.
  - El adaptador de prueba (`test`) **no funciona en producción**: ahí cuenta como `none`.
  - Sin adaptador real, el endpoint responde un error propio "no configurado" (p. ej. **503 `integration_not_configured`**) y la pantalla lo muestra así.
  - **Nunca se simula un éxito** (un envío, una firma, un cobro).
- **Lo que pide el usuario y no se puede entregar:** si existe una alternativa manual, se ofrece (p. ej. **copiar** un enlace para mandarlo por fuera). Si no, se informa que todavía no está disponible.
- **Logs:** nunca llevan el destino (email, celular) ni el contenido (códigos, textos); solo canal y propósito. En pantalla, el destino se muestra enmascarado (`a***@d***.com`, `*** *** **12`).
- **Probar a mano en desarrollo:** si el adaptador de prueba guarda los mensajes en memoria, hace falta una forma de verlos que no exista en producción y no pase por los logs. Por ejemplo, un endpoint solo de desarrollo o un archivo local ignorado por git.
- **Un integrador externo** (orquestadores como n8n, agentes de IA) entra **solo por la API**, con una credencial técnica por organización y las mismas reglas y permisos que una persona.
- Archivos: se guarda solo lo que no se puede regenerar; claves por organización y por huella (`sha256`), sin sobrescribir ni borrar.

### 7.1 Notificaciones y eventos: cuándo hace falta un broker o Redis

Tener notificaciones **no** implica Kafka ni Redis. Se decide por necesidad, y la decisión se escribe en [stack.md](stack.md):

| Si la entrega es… | Usar |
|---|---|
| de bajo volumen, por uno o dos canales, sin orden estricto, con reintentos simples | **outbox + worker + adaptador del proveedor** (el punto de partida por defecto) |
| de alto volumen; con fan-out a varios consumidores o canales (email, push, WhatsApp, webhooks); con reintentos y cola de errores (DLQ), replay, backpressure u orden por clave | un **broker o bus de eventos** (Kafka o un equivalente: RabbitMQ, NATS, una cola gestionada), alimentado desde el outbox |

- **Outbox:**
  - el evento se inserta en una tabla `outbox` **en la misma transacción** que el cambio de negocio;
  - un worker lo entrega y marca el resultado;
  - la entrega es idempotente (clave de deduplicación) y se reintenta con espera creciente;
  - si no se puede entregar, termina en un estado final de error visible, nunca en un descarte silencioso.
- **Redis es un complemento, no la fuente de verdad:**
  - sirve para caché, rate limiting, deduplicación, locks o elección de líder, pub/sub o una cola liviana;
  - lo que se tiene que entregar vive en la base (outbox), no solo en Redis.
- **En un proyecto chico o mediano no se agregan broker y Redis desde el inicio:**
  - se empieza por el outbox;
  - cada pieza se suma cuando aparece la necesidad que la justifica, en un hito propio (migración, `stack.md` y flujo).

## 8. Elegir o cambiar el stack

- El stack se declara en [stack.md](stack.md) **antes** de escribir código, con sus equivalencias de patrones y sus comandos.
- Cambiar una tecnología es un hito propio: se actualiza `stack.md`, y se verifica que cada norma siga teniendo su equivalencia.
