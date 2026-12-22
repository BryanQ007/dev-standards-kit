# Normas de contenedores

> **Aplica a:** todo `Dockerfile`, `compose*.yaml` y `.dockerignore` del proyecto. El armado elegido y las imágenes de cada servicio se declaran en [stack.md §1.1](stack.md). Qué pide cada nivel de exigencia: [levels.md §2](levels.md).
> Relacionadas: [security.md §8](security.md) · [operations.md](operations.md) · [architecture.md §7](architecture.md) · procedimiento `std-dependency-audit`

La meta: **la misma imagen corre igual en todos los entornos, sale de una fuente confiable y no lleva nada que no necesite.**

## 1. El armado: se pregunta, nunca se supone

Antes de escribir el primer `Dockerfile`, **la persona elige el armado**. El asistente pregunta, propone una opción con su porqué y no avanza sin respuesta. Lo elegido queda en `stack.md §1.1`, con la lista de servicios, y el porqué en una decisión técnica (`docs/decisions/`, [workflow.md §1.1](workflow.md)).

| Armado | Qué contenedores | Cuándo conviene |
|---|---|---|
| **Separado** (propuesta por defecto) | Uno para el **frontend**, uno para el **backend**, uno para el **worker** si hay tareas en segundo plano (la misma imagen del backend, otro comando), y en local uno para la **base** y otro para el **almacenamiento** si se usa | Front y back se despliegan o escalan por separado, o el frontend tiene servidor propio (SSR) |
| **Monolítico** | Una sola imagen de aplicación: el backend sirve el build estático del frontend. La base y el almacenamiento siguen aparte | Prototipo o sistema interno chico, frontend sin servidor propio, un solo equipo |

- **La base y el almacenamiento nunca van dentro de la imagen de la aplicación**, en ningún armado: tienen su propio ciclo de vida, sus backups y sus datos.
- **Un proceso por contenedor.** Nada de supervisores que arrancan varios servicios en la misma imagen.
- **Cambiar de armado es un hito propio:** se escribe una decisión que reemplaza a la anterior y se actualizan `stack.md`, los `Dockerfile`, los `compose` y el runbook.

## 2. Imágenes confiables

- **Solo de fuentes confiables**, en este orden:
  1. imágenes oficiales del registro (*Docker Official Images*: `node`, `python`, `postgres`…);
  2. de un editor verificado, o del registro del propio fabricante;
  3. una imagen propia construida desde una de las anteriores.

  Nunca la imagen de una cuenta desconocida, aunque tenga muchas descargas. Si no hay una confiable, se construye desde una base oficial.
- **Versión exacta y fijada por digest:** `node:24.11-alpine@sha256:…`, nunca `latest` ni una etiqueta flotante como `node:24` ([security.md §8.2](security.md)).
- **Antigüedad mínima** de `stack.md` también para las imágenes ([security.md §8.3](security.md)).
- **La variante más chica que funcione** (`-slim`, `-alpine` o *distroless*): menos paquetes, menos vulnerabilidades. Si una dependencia nativa no anda en Alpine, se usa `-slim` y se anota el motivo.
- **El runtime coincide con `stack.md`:** la misma versión de Node.js, Python o del motor de base en la imagen, en CI y en los equipos.
- **Se escanean** en la rutina de dependencias (`docker scout cves` u otro escáner). Actualizar una imagen o su digest es un cambio de dependencia: va como hito, con la verificación del stack.

## 3. Cómo se escribe un `Dockerfile`

Un `Dockerfile` por pieza (`<frontend>/Dockerfile`, `<backend>/Dockerfile`), con **etapas**:

| Etapa | Para qué | Qué tiene |
|---|---|---|
| `deps` | Instalar dependencias | Solo los manifiestos y el lockfile, para aprovechar la caché |
| `dev` | Desarrollo local | Dependencias de desarrollo; el código se monta como volumen |
| `build` | Compilar | El código y las herramientas de compilación |
| `runtime` | Lo que se despliega | Solo lo necesario para correr: sin compiladores, tests ni dependencias de desarrollo |

- **Instalación con lockfile:** `pnpm install --frozen-lockfile`, `uv sync --frozen` o el equivalente del stack. pnpm en la versión exacta de `packageManager` ([security.md §8.1](security.md)).
- **Usuario sin privilegios:** la etapa `runtime` termina con `USER` de un usuario que no es root. Los archivos de la app son de root y de solo lectura para ese usuario.
- **Sin secretos en la imagen:**
  - nunca `COPY .env` ni `ENV` con una clave;
  - lo que se necesita para compilar (un token de un registro privado) entra con `RUN --mount=type=secret`, que no queda en ninguna capa;
  - los secretos de ejecución los inyecta la plataforma al arrancar.
- **`.dockerignore` siempre**, como mínimo: `.git`, `node_modules`, `.venv`, `.env*` (salvo `.env.example`), resultados de tests y builds locales.
- **Nada de `curl … | sh`** ni descargas sin verificar su checksum.
- **Arranque y apagado:** `CMD` en forma de lista (`["node", "server.js"]`), para que el proceso reciba la señal de apagado y termine lo que está haciendo ([operations.md §5](operations.md)).
- **Control de estado:** `HEALTHCHECK` contra `/health/live` o el control equivalente de la plataforma ([operations.md §1](operations.md)).
- **Logs a la salida estándar**, nunca a archivos dentro del contenedor ([operations.md §2](operations.md)).
- **Identificada:** etiqueta con la versión o el commit (`org.opencontainers.image.revision`). Se construye una vez y se promueve ([operations.md §7](operations.md)).

## 4. Un armado por entorno

**La imagen es la misma en todos los entornos; lo que cambia es la configuración y lo que corre a su alrededor.** No hay un `Dockerfile` distinto por entorno: se usa la etapa que corresponde.

| Entorno | Archivo | Etapa | Qué cambia |
|---|---|---|---|
| Desarrollo | `compose.yaml` + `compose.dev.yaml` | `dev` | Código montado con recarga, base y almacenamiento locales con volúmenes con nombre, datos sintéticos |
| Tests y CI | `compose.yaml` + `compose.test.yaml` | `runtime` (o `dev` para correr los tests) | Base efímera, sin volúmenes persistentes; se borra al terminar |
| Prueba y producción | El manifiesto de la plataforma o `compose.prod.yaml` | `runtime` | Imagen por versión desde el registro, nunca construida en el servidor. Base gestionada o con volumen y backup ([operations.md §6](operations.md)) |

- **Variables:** `.env.example` versionado con todas las claves y sin valores reales; un `.env` por entorno que no se versiona. En prueba y producción, los secretos salen del gestor de la plataforma.
- **Los entornos no comparten nada:** ni base, ni volumen, ni bucket, ni credenciales.
- **En producción:** política de reinicio, límites de memoria y CPU, y el sistema de archivos de solo lectura salvo las carpetas temporales que hagan falta.

## 5. Red y puertos

- Los servicios se hablan por una **red interna**, por nombre de servicio (`backend:8000`), nunca por IP.
- **Solo publica puerto lo que recibe tráfico de afuera:** el frontend o el proxy. La base, el almacenamiento y el worker no publican ninguno fuera de desarrollo.
- **En desarrollo** los puertos se publican solo en `127.0.0.1` (`"127.0.0.1:5432:5432"`), no en todas las interfaces de la red.

## 6. Almacenamiento de archivos

- Si el proyecto guarda archivos, en local corre un **servicio propio** compatible con la API del proveedor (p. ej. un emulador de S3 con imagen confiable), y en prueba y producción, el proveedor real.
- La aplicación habla con él por el puerto de almacenamiento ([architecture.md §7](architecture.md)): el mismo código en todos los entornos, cambia solo la configuración.
- **Los archivos subidos nunca se guardan en el sistema de archivos del contenedor** de la aplicación: se pierden al recrearlo y no se pueden repartir entre instancias.

## 7. Asistentes de IA

- **Preguntan el armado** (§1) antes del primer `Dockerfile`, y no lo cambian por su cuenta.
- No borran contenedores, volúmenes ni imágenes (`docker volume rm`, `docker system prune`, `compose down -v`) sin confirmación ([security.md](security.md)): un volumen borrado es una base perdida.
- No suben imágenes a un registro ni despliegan ([operations.md §10](operations.md)).
- Después de cambiar una imagen, la reconstruyen **y recrean** el contenedor, y comprueban que quede `healthy` ([workflow.md](workflow.md)).

## 8. Checklist de un `Dockerfile` o `compose` nuevo

- [ ] El armado está elegido por la persona y anotado en `stack.md §1.1`.
- [ ] Imagen base oficial o verificada, con versión exacta, digest y la antigüedad mínima.
- [ ] Etapas separadas; la de `runtime` sin herramientas de compilación ni dependencias de desarrollo.
- [ ] Usuario sin privilegios, `.dockerignore` y ningún secreto en las capas.
- [ ] Instalación con lockfile y el mismo gestor que el proyecto.
- [ ] `HEALTHCHECK` o control de la plataforma, logs a la salida estándar y `CMD` en forma de lista.
- [ ] La base y el almacenamiento sin puerto público; en desarrollo, solo en `127.0.0.1`.
- [ ] Un `compose` por entorno sobre la misma imagen; ningún recurso compartido entre entornos.
