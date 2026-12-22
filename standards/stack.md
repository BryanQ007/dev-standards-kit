# Stack del proyecto

> **Este archivo lo completa cada proyecto.** Las demás normas son independientes de la tecnología; acá se declara con qué se implementan. Si un dato no aplica, poné `—`. Para completarlo con ayuda: skill `std-stack-setup`, o copiá un perfil de `profiles/` del kit.
>
> Las normas y las skills leen de acá: las carpetas, los comandos de verificación y las equivalencias de cada patrón.
>
> Elegir o cambiar una fila que no viene de un perfil deja una decisión técnica en `docs/decisions/` ([workflow.md §1.1](workflow.md)).

## 1. Tecnologías

| Capa | Tecnología y versión | Notas |
|---|---|---|
| Nivel de exigencia | `<prototipo / interno / producción>` | Qué se ajusta en cada nivel: [levels.md](levels.md) |
| Frontend: framework | `<p. ej. Next.js 15 / React + Vite / Nuxt / Angular>` | |
| Frontend: lenguaje | `<p. ej. TypeScript estricto>` | |
| Frontend: estilos | `<p. ej. Tailwind / CSS Modules / SCSS>` | |
| Frontend: UI kit base | `<propio en components/ui/ · librería>` | |
| Backend: framework | `<p. ej. FastAPI / NestJS / Django / Spring Boot / Laravel>` | |
| Backend: lenguaje | `<p. ej. Python 3.12 / TypeScript / Java 21 / PHP 8.3>` | |
| Base de datos | `<p. ej. PostgreSQL 16 (Supabase) / MySQL 8>` | ¿Tiene RLS? `<sí/no>` |
| Acceso a datos | `<cliente API / ORM / query builder>` | |
| Migraciones | `<Alembic / Prisma / TypeORM / Flyway / Django migrations>` | |
| Autenticación | `<proveedor y formato del token>` | |
| Almacenamiento de archivos | `<S3 compatible / proveedor>` | |
| Notificaciones y eventos | `<outbox + worker / broker (Kafka, RabbitMQ…) / —>` | Redis: `<no / caché · rate limiting · locks>` · criterio: [architecture.md §7.1](architecture.md) |
| Contenedores | `<Docker Compose / —>` · armado `<separado / monolítico>` | Lo elige la persona ([containers.md §1](containers.md)); servicios en §1.1 |
| Hosting y despliegue | `<plataforma y cómo se publica una imagen>` | [operations.md §7](operations.md) |
| Logs, métricas y alertas | `<dónde se ven; librería de logs en JSON>` | [operations.md §2 y §4](operations.md) |
| Tests en el navegador | `<p. ej. Playwright / —>` | [testing.md §5](testing.md) |
| Accesibilidad | `<plugin del linter · analizador (p. ej. axe-core)>` | [accessibility.md §3](accessibility.md) |
| Límites del código | `<reglas del linter · p. ej. import-linter / dependency-cruiser>` | Funciones y módulos: [code-design.md §6](code-design.md) |
| Presupuestos de rendimiento | `<p95 lectura 300 ms · escritura 800 ms · JS inicial por ruta 200 KB>` | [performance.md](performance.md) |
| Gestor de paquetes JS | `pnpm` (nunca `npm` ni `npx`: `pnpm exec`, `pnpm dlx`) | Con `minimumReleaseAge` y scripts de instalación bloqueados ([security.md §8](security.md)) |
| Gestor de paquetes del backend | `<p. ej. uv / poetry / pip con --require-hashes / pnpm / Maven>` | Con lockfile; antigüedad mínima si lo permite (`uv --exclude-newer`) |
| Antigüedad mínima de una versión nueva | `<p. ej. 7 días>` | Ningún paquete ni imagen más nuevo que esto |

### 1.1 Servicios de contenedores

Una fila por contenedor ([containers.md](containers.md)). Sin contenedores, `—`.

| Servicio | Imagen base (versión y digest) | Entornos | Puerto publicado |
|---|---|---|---|
| `<frontend>` | `<p. ej. node:24.11-alpine@sha256:…>` | `<dev · test · prod>` | `<3000 / solo vía proxy>` |
| `<backend>` | `<…>` | `<…>` | `<ninguno fuera de dev>` |
| `<worker>` | `<misma imagen que backend / —>` | `<…>` | ninguno |
| `<base>` | `<p. ej. postgres:16.6-alpine@sha256:…>` | `<dev · test>` (en prod, `<gestionada / contenedor con volumen>`) | `127.0.0.1` en dev |
| `<almacenamiento>` | `<emulador compatible / —>` | `<dev · test>` | `127.0.0.1` en dev |

## 2. Carpetas

| Qué | Ruta |
|---|---|
| App frontend | `<frontend>/` |
| App backend | `<backend>/` |
| Componentes genéricos (UI kit) | `<frontend>/src/components/ui/` |
| Features del frontend | `<frontend>/src/features/<mod>/` |
| Módulos del backend | `<backend>/app/modules/<mod>/` |
| Archivo de tema (único con colores) | `<frontend>/src/theme/theme.config.ts` |
| Migraciones | `<backend>/…` |
| Seeders | `<backend>/…` |
| Tests unitarios / integración | `<backend>/tests/unit/` · `<backend>/tests/` |

## 3. Equivalencias de los patrones

Cómo se implementa en este stack cada pieza que piden las normas:

| Norma | En este proyecto |
|---|---|
| Vista sin lógica + lógica aparte (frontend) | `<p. ej. X.tsx + useX.ts / X.vue + useX.ts (composable) / componente + servicio>` |
| Funciones puras del frontend | `<p. ej. X.utils.ts · features/<mod>/utils/>` |
| Service del frontend sobre un cliente HTTP | `<p. ej. features/<mod>/services/*.service.ts + ApiClient>` |
| Router / controller (backend) | `<p. ej. router.py / *.controller.ts / views.py>` |
| Service (coordina) | `<…>` |
| Reglas puras (backend) | `<p. ej. modules/<mod>/rules.py>` |
| Handler por caso de uso (si el service crece) | `<p. ej. modules/<mod>/handlers/<accion>.py · queries/>` |
| Unit of work | `<transacción del ORM / función SQL si la API no abre transacciones>` |
| Repository / DAO | `<…>` |
| DTO de entrada y salida | `<Pydantic / class-validator / serializers / records>` |
| Inyección de dependencias | `<Depends / módulos de Nest / constructor + contenedor>` |
| Errores de dominio → HTTP | `<handler global / filter / middleware>` |
| Puerto + adaptador de integraciones | `<…>` |
| Fakes para tests unitarios | `<…>` |

## 4. Comandos de verificación

| Qué | Comando |
|---|---|
| Formato frontend | `<p. ej. pnpm exec prettier --write <archivos>>` |
| Lint frontend | `<p. ej. pnpm exec eslint <archivos>>` |
| Tipos frontend | `<p. ej. pnpm exec tsc --noEmit -p .>` |
| Lint backend | `<p. ej. ruff check app tests>` |
| Límite de 200 líneas | `sh .githooks/check_files.sh` (si se instaló con `--ci`; si no, la regla `max-lines` del linter) |
| Límites entre módulos | `<p. ej. lint-imports · pnpm exec depcruise src>` |
| Tests unitarios | `<…>` |
| Tests de integración de un módulo | `<…>` |
| Suite completa | `<…>` |
| Tests en el navegador | `<p. ej. pnpm exec playwright test>` |
| Tamaño del bundle | `<analizador del framework>` |
| Generar el SQL de una migración | `<…>` |
| Levantar el entorno | `<p. ej. docker compose up -d>` |
| Versión de la base (última migración) | `<p. ej. select version_num from alembic_version; · select version, name, applied_at from schema_migrations order by applied_at desc limit 1;>` |
| Desplegar · volver atrás | `<comando para publicar una versión>` · `<comando para publicar la anterior>` (procedimiento `std-release`) |
| Backup · restauración | `<…>` · `<…>` (siempre en un entorno aislado) |
| Auditoría de dependencias | `<p. ej. pnpm audit --prod · uv run pip-audit · docker scout cves <imagen>>` (procedimiento `std-dependency-audit`) |
| Fecha de publicación de una versión | `<p. ej. pnpm view <paquete>@<versión> time --json · PyPI: https://pypi.org/pypi/<paquete>/<versión>/json>` |

## 5. Particularidades del stack

Advertencias propias de estas herramientas (las normas generales no las conocen):

- `<p. ej. no correr el build con el servidor de desarrollo activo si comparten carpeta>`
- `<p. ej. después de reconstruir una imagen, recrear el contenedor>`

## 6. Idioma

- Documentación, commits y textos visibles: `<español / inglés…>`
- Identificadores de código: inglés.
- Locale y moneda por defecto: `<p. ej. es-AR / ARS>`
