# Changelog

## 1.9.0 — 2026-12-22

**Instalar solo lo que el proyecto usa: áreas**
- El menú pregunta qué tiene el proyecto: `frontend`, `backend`, `database`, `containers` (`--areas` / `-Areas`). Se instalan las normas, las skills y las reglas de herramienta de esas áreas; lo común (arquitectura, seguridad, tests, hitos, operación, rendimiento, flujos) va siempre.
- El mapa está en `scripts/lib/areas.txt`. Queda anotado en el manifiesto (`areas=`): `--update` nunca trae un área que no se eligió. Para sumar una, se instala sin `--update` eligiendo solo esa.
- Un proyecto instalado antes de esta versión conserva todas las áreas: nada se borra.

**Actualizar sin romper nada**
- `--update` crea los documentos que entraron al kit después de la versión instalada (`templates/docs/since.txt`), como `docs/decisions/`, y nunca repone uno que el proyecto borró.
- Al terminar muestra la lista de `.new` para combinar y **lo que pide cada versión nueva**, sacado del CHANGELOG (la línea "Para actualizar un proyecto" de cada versión).
- El menú avisa si el proyecto tiene cambios sin commitear antes de actualizar.
- **`docs/standards/project-rules.md`:** las reglas propias del equipo van ahí, no editando las normas. El kit nunca lo toca. Los puentes de cada herramienta lo cargan.
- Skill nueva **`std-kit-update`**: simula, aplica cuando la persona confirma, combina los `.new` (pasando lo propio a `project-rules.md`), suma a `stack.md` lo que pide cada versión y entrega el commit.

**Al día:** el índice de normas, `workflow.md`, las reglas de cada herramienta, los menús, los tests de los instaladores (áreas, plantillas nuevas, notas del CHANGELOG) y el README (Tutorial 0 y "Actualizar un proyecto").

**Para actualizar un proyecto:** `--update` crea `docs/standards/project-rules.md` y, si venís de antes de la 1.8.0, `docs/decisions/`. Si el equipo había editado alguna norma, pasá esas reglas a `project-rules.md` (skill `std-kit-update`).

## 1.8.0 — 2026-12-21

**Decisiones técnicas (ADR): `workflow.md §1.1`**
- Cuándo se escribe una: elegir o cambiar una tecnología de `stack.md`, el armado de contenedores, una pieza de infraestructura, un contrato incompatible, o apartarse de una norma para siempre.
- Una por archivo en `docs/decisions/NNNN-titulo.md`, con índice. Estados `propuesta`, `aceptada`, `descartada` y `reemplazada por NNNN`. **Una aceptada no se edita: se reemplaza.**
- La redacta el asistente con las opciones y una recomendación; la acepta la persona. Va en el mismo commit que el cambio y no cuenta para el límite del hito.
- Plantillas nuevas `templates/docs/decisions/README.md` y `0000-plantilla.md`. El instalador ahora copia también las subcarpetas de `templates/docs/`.
- Skill nueva **`std-decision-record`**.

**Skills de Claude Code sin duplicar**
- Antes, cada skill quedaba dos veces, idéntica: en `docs/standards/skills/` y en `.claude/skills/`. Si alguien editaba una, las dos copias se separaban.
- Ahora `.claude/skills/<skill>/SKILL.md` es un **puente** que genera el instalador: el mismo encabezado (nombre y descripción, que Claude Code usa para activarla) y una línea que apunta al procedimiento real en `docs/standards/skills/`. En una instalación completa, `.claude/skills/` pasa de 58 KB a 10 KB.
- `--update` convierte las skills que el proyecto no modificó. Si ajustaste alguna en `.claude/skills/`, queda el puente en `.new`: pasá el ajuste a `docs/standards/skills/`.
- Las skills personales (`--personal-skills`) siguen completas: fuera del proyecto no hay `docs/` al que apuntar.

**Al día:** `levels.md`, el índice de normas (regla 20), `stack.md`, `containers.md`, `architecture.md`, las skills de stack, hitos, revisión y adopción, el informe de adopción, las reglas de cada herramienta y los tests de los instaladores (con el puente de las skills). README: Tutorial 12.

**Para actualizar un proyecto:** `docs/decisions/` la crea `--update` desde la 1.9.0; con el instalador de la 1.8.0, copiá la carpeta desde `templates/docs/decisions/` del kit.

## 1.7.0 — 2026-12-21

**Diseño del código: norma nueva `standards/code-design.md`**
- Funciones de hasta 40 líneas, 4 parámetros, 3 niveles de anidación y complejidad 10, con salidas tempranas y sin efectos escondidos.
- **Reglas puras y coordinadores:** cada `RN-xx` que se decide con datos es una función pura en `rules`, que se prueba sin fakes; el service, el handler o el hook solo coordinan.
- **Límites entre módulos:** cada módulo tiene una entrada pública; nadie importa el repository, el DAO ni los componentes internos de otro; sin ciclos.
- Se controla con el linter (ruff, ESLint) y con `import-linter` o `dependency-cruiser`. En un proyecto existente, primero como advertencia.

**Backend: handlers por caso de uso y unit of work (`backend.md §3.1 y §3.2`)**
- Con más de unas 5 operaciones, el service se parte en un handler por caso de uso, con las consultas aparte.
- Una operación que cambia varios agregados abre la transacción con un unit of work inyectado, sin SQL en el service.
- La tabla de responsabilidades por capa queda solo en `backend.md §3`; `architecture.md` apunta ahí.

**Rendimiento: norma nueva `standards/performance.md`:** paginación en el servidor, sin consultas dentro de bucles, índices, timeouts, tareas largas en segundo plano, presupuestos de backend y de Core Web Vitals, y medir antes de optimizar.

**Accesibilidad: norma nueva `standards/accessibility.md`:** WCAG 2.2 AA. Elementos nativos, teclado, foco, formularios, contraste, avisos en `aria-live`, y cómo se verifica (linter, analizador, teclado, lector de pantalla).

**Tests en el navegador (`testing.md §5`):** los flujos críticos de punta a punta, contra una base descartable, buscando por rol y con el analizador de accesibilidad en cada pantalla. Las secciones siguientes de `testing.md` se corren un número.

**Al día:** `levels.md`, `stack.md` y los perfiles (herramientas, equivalencias, comandos y reglas del linter), `frontend.md`, `database.md`, `design-system.md`, `workflow.md`, las skills de backend, tests, frontend, revisión y adopción, el informe de adopción y las reglas de cada herramienta. README: Tutorial 11.

**Para actualizar un proyecto:** `--update`. `stack.md` no se toca: sumá a mano las filas nuevas de §1 (tests en el navegador, accesibilidad, límites del código, presupuestos), de §3 (reglas puras, handlers, unit of work, funciones puras del frontend) y de §4 (límites entre módulos, tests en el navegador, tamaño del bundle).

## 1.6.1 — 2026-12-18

**Contenedores: norma nueva `standards/containers.md`**
- El armado lo elige la persona: **separado** (frontend, backend, worker, y en local base y almacenamiento) o **monolítico** (el backend sirve el frontend). El asistente lo pregunta antes del primer `Dockerfile` y queda en `stack.md §1.1`, con cada servicio y su imagen.
- Imágenes solo oficiales o de editores verificados, con versión exacta, digest y la antigüedad mínima.
- `Dockerfile` por etapas, usuario sin privilegios, `.dockerignore` y ningún secreto en las capas.
- La misma imagen en todos los entornos, con un `compose` por entorno; los entornos no comparten base, volúmenes ni credenciales. Base y almacenamiento sin puerto público.
- Al día: `security.md §8.2`, `levels.md`, `std-stack-setup`, `std-dependency-audit`, `std-code-review`, `std-project-adoption`, los perfiles y las reglas de cada herramienta. README: Tutorial 10.

**Para actualizar un proyecto:** `--update`. `stack.md` no se toca: sumá a mano la fila del armado de contenedores y la tabla §1.1.

## 1.6.0 — 2026-12-18

**Operación: norma nueva `standards/operations.md`**
- Estado del servicio, logs en JSON, `request_id`, métricas y alertas, tareas programadas, backups con prueba de restauración, despliegue, vuelta atrás e incidentes.
- Los cambios de base van en pasos compatibles con la versión anterior. La bajada de una migración no se corre en un entorno con datos reales.
- El asistente prepara y verifica; la persona despliega.
- `levels.md` dice qué parte pide cada nivel.

**Skill nueva `std-bugfix`:** corrige un error en orden: reproducirlo, encontrar la causa, escribir un test que falle, corregir lo mínimo y revisar si dañó datos.

**API y fechas (`architecture.md §4.1 a §4.4`)**
- Límite de peticiones en login, recuperación, enlaces públicos, envíos, subidas y exportaciones: 429 `rate_limited`.
- Edición simultánea con `row_version`: 409 `stale_record`, en lugar de pisar en silencio.
- `Idempotency-Key` en lo que cobra, envía o confirma: un doble clic no duplica.
- Momentos en `timestamptz` (UTC) y días del calendario en `date`. "Hoy" se calcula con la zona horaria de la organización, y los tests usan un reloj fijo.
- Al día: `database.md`, `frontend.md`, `testing.md` y las reglas de cada herramienta.

**Skill nueva `std-release`:** prepara un despliegue con su orden, su backup y su vuelta atrás, y deja el registro.

**Plantilla nueva `docs/runbook.md`:** entornos, responsables, backups, alertas e incidentes. Se crea al instalar; `--update` avisa si falta.

**Al día:** `std-code-review`, `std-project-adoption`, `stack.md` y los perfiles (hosting, logs, despliegue, backup), las reglas de cada herramienta y el informe de adopción. README: Tutorial 9.

**Corrección:** la regla de Cline decía "no commitear sin autorización" y, más abajo, que el asistente no commitea. Queda lo segundo, como en las demás herramientas.

**Para actualizar un proyecto:** `--update`. `stack.md` no se toca: sumá a mano las filas nuevas de hosting, logs, despliegue y backup.

## 1.5.0 — 2026-12-15

**Niveles de exigencia: `prototipo`, `interno` y `producción`**
- Norma nueva `standards/levels.md`: qué se ajusta en cada nivel (tests, documentos previos, rutinas, tamaño de los hitos), qué no se ajusta nunca y cómo se sube de nivel.
- Se declara en `stack.md §1`. **Sin declarar, vale `producción`**: un proyecto que ya usa el kit sigue igual.
- Al día: las reglas de cada herramienta, las skills de stack, hitos, revisión, adopción y dependencias, y las plantillas del plan y del informe.

**Controles automáticos, opcionales: `--ci` / `-Ci`**
- `.githooks/check_files.sh`, para el pre-commit y CI: 200 líneas por archivo, `.env`, claves, `package-lock.json` y secretos con formato conocido. Excepciones con motivo en `.githooks/exceptions.txt`.
- `.github/workflows/checks.yml`: una plantilla por perfil y una genérica. Acciones fijadas por SHA, permisos de solo lectura y auditoría semanal de dependencias.
- Se copian, no se activan: los pasos los muestra el instalador y están en el Tutorial 8. `--update` actualiza los scripts y no toca el workflow ni las excepciones.
- El menú lo pregunta en las opciones 1, 2 y 3. Por defecto, no.
- Los perfiles citaban `scripts/check_max_lines.py`, que el kit nunca trajo: ahora apuntan a `check_files.sh`.

**Tests:** `tests/checks_test.sh`, y casos de `--ci` en los dos tests de los instaladores.

## 1.4.0 — 2026-12-15

**Actualizar un proyecto sin perder cambios: `--update` / `-Update`**
- Actualiza lo que el proyecto no modificó. Lo modificado no se toca: si el kit también lo cambió, deja la versión nueva al lado, en `.new`.
- No repone lo que el proyecto borró, no borra lo que el kit dejó de traer (avisa) y no toca `stack.md` ni `docs/`.
- **Manifiesto** `docs/standards/.kit-manifest`: versión del kit, herramientas, skills, perfil y huella de cada archivo. Lo escribe cada instalación y se commitea con el proyecto. La huella ignora los fines de línea.
- **Proyectos anteriores a la 1.4.0**, sin manifiesto: se detecta lo instalado y se compara con las huellas de las versiones publicadas (`scripts/lib/known_hashes.txt`).
- Menú: opción nueva **4. Actualizar**. Ver las skills pasa a la 5, y ver los perfiles, a la 6.

**Base de la documentación del proyecto**
- Plantillas nuevas en `templates/docs/`: `context.md`, `business_rules.md`, `plan.md` y `changelog.md`, junto a `current_stage.md`. Se crean en `docs/` si faltan y nunca se pisan.

**Tests de los instaladores**
- `tests/install_test.sh` y `tests/install_test.ps1`, sin dependencias. El de PowerShell comprueba también que los dos instaladores escriben el mismo manifiesto.
- GitHub Actions (`.github/workflows/tests.yml`): Linux, macOS y Windows, con PowerShell 5.1 y 7.

**Instaladores**
- La copia y el manifiesto pasan a `scripts/lib/`.
- `install.sh`: una opción sin su valor (`--target` solo) da un error claro.

## 1.3.1 — 2026-12-15

**Correcciones de los instaladores (sh y PowerShell)**
- **Actualizar con `--force` ya no borra `docs/standards/stack.md`.** Antes lo reemplazaba por la plantilla, y una segunda corrida también pisaba el respaldo. Ahora solo se reemplaza si se pide un perfil con `--stack`.
- **Un respaldo nunca pisa a otro:** `.bak`, `.bak.1`, `.bak.2`…
- **Un archivo igual al del kit no se copia ni genera respaldo** ("sin cambios").
- **`--tools` con un nombre que no existe da error** y no copia nada. Antes terminaba en "Listo" sin instalar las reglas. `none` sigue siendo válido.
- **`docs/current_stage.md` se crea si falta**, desde `templates/current_stage.md`. `CLAUDE.md` lo importaba y no existía. Si ya existe, no se toca nunca.

**pnpm 11 y Node.js 25**
- `allowBuilds` en lugar de `onlyBuiltDependencies`, que pnpm 11 eliminó, y los ajustes en `pnpm-workspace.yaml`, no en `.npmrc`.
- pnpm se instala en versión exacta con `npm install -g pnpm@x.y.z`, sin Corepack: Node.js 25 ya no lo incluye.
- Al día: `security.md §8.1`, `std-dependency-audit`, `std-code-review` y el Tutorial 7.

**Menú (cambios del 2 y el 5 de noviembre que no estaban anotados)**
- Las opciones 1, 2 y 3 preguntan las herramientas en dos pasos: editor o IDE, y asistente de IA. Solo se crean las carpetas de lo elegido.
- La opción 1 instala todas las skills con las reglas de las herramientas elegidas, no las de todas.

**Para actualizar un proyecto:** `sh scripts/install.sh --target <proyecto> --tools <las que usa> --force --apply`. Si una actualización anterior reemplazó tu `stack.md`, recuperalo del historial de git del proyecto.

## 1.3.0 — 2026-10-29

**Menú de instalación por consola**
- **Puntos de entrada en la raíz del kit**, lo primero que se corre después de clonar (git no ejecuta nada al clonar, por seguridad):
  - `install.sh` (macOS, Linux, Git Bash);
  - `install.ps1` (PowerShell);
  - `install.cmd` (doble clic en Windows).
- `scripts/menu.sh` y `scripts/menu.ps1`, con el mismo flujo:
  - **opciones:** 1. todo el kit · 2. elegir skills y herramientas · 3. adoptar en un proyecto ya creado · 4. ver qué hace cada skill · 5. ver los perfiles de stack · 0. salir;
  - **preguntas:** la ruta (que exista), el stack (perfil o plantilla), las skills por número (o `todas`) y las herramientas por número (`todas` o `ninguna`);
  - **resumen y simulación siempre**, y se instala solo con `s`.
- Instaladores: opciones nuevas **`--skills a,b` / `-Skills`**, que instala solo esas skills con el nombre validado, y **`--list-skills` / `-ListSkills`**.
- **Probado:**
  - `sh` y PowerShell con respuestas simuladas (opción 2 con 2 skills y 1 herramienta, "N" → no copia nada);
  - `sh` en modo adopción sin herramientas, con "s" → 26 archivos: normas, skills e informe;
  - los scripts de PowerShell, guardados con BOM para que PowerShell 5.1 lea bien los acentos.
- README: **Tutorial 0, instalar con el menú**, el árbol de contenidos y la seguridad del menú.

**El kit fuera del repo del proyecto y sin vínculo de subida**
- README, sección nueva **"Dónde poner el kit"**:
  - el kit no se pega en el proyecto: el instalador copia archivos y **nunca copia `.git`**;
  - **Forma A:** carpeta propia, con `git remote remove origin` para que no se pueda hacer push al kit;
  - **Forma B:** ZIP o clon sin `.git`;
  - **Forma C:** dentro del proyecto, pero en el `.gitignore` y sin `.git`, con la verificación `git check-ignore`;
  - **Forma D:** de una sola vez, en una carpeta temporal;
  - qué queda en el proyecto con cualquiera de las cuatro.
- El menú (sh y PowerShell) **avisa** si el kit está dentro del proyecto y git no lo ignora, y si el kit sigue conectado a su repositorio por `.git`. Probado con un repo temporal: avisa sin `.gitignore` y no avisa con él.

## 1.2.0 — 2026-10-29

Reglas aprendidas en el uso real del kit. Todo es genérico: nada depende de un proyecto ni de una herramienta.

**Proceso (`workflow.md`, `std-milestone`)**
- **La documentación no cuenta para el límite de 5 archivos de trabajo y va siempre en el mismo commit:** reglas, modelo, arquitectura, flujos, specs y normas. Los 5 de trabajo son código, tests, migraciones, SQL y configuración.
- Cada flujo, spec o regla marca qué está **construido** y qué es **diseño**.
- Un solo hito por vez en el árbol de trabajo; antes de empezar, confirmar que el anterior está commiteado.
- Identificador de hito único: se busca en el plan antes de nombrarlo.
- Archivo que pasa las 200 líneas durante el hito: se extrae en ese hito; si eso supera el límite, se mueve lo no esencial al siguiente.
- Changelog con la sección **"Cómo se usa"** cuando cambia algo para quien usa el sistema, incluido lo que todavía no funciona.
- Commits: sin coautores ni atribuciones si así se pidió; si no hay autorización, stage + mensaje listo para copiar.

**Seguridad (`security.md`)**
- Motivo **solo cuando aporta**: obligatorio en excepciones y reversiones, comentario opcional en los pasos normales, según el catálogo de acciones.
- Sección nueva: **enlaces públicos y códigos de un solo uso** (solo la huella, el mismo 410, código con huella atada al enlace, lo de un solo uso se gasta al final, `noindex` y sin *referrer*).
- Asistentes: verificar sin tocar datos compartidos; no abrir aplicaciones de la persona por su cuenta.
- Sección nueva **§7 Auditoría de seguridad**:
  - la skill externa `security-audit` de Cloudflare (`pnpm dlx skills add https://github.com/cloudflare/security-audit-skill --skill security-audit`);
  - cuándo correrla y qué hacer con los hallazgos;
  - los cuidados por ser de un tercero: la instala la persona, se revisa antes y se fija la versión.
  - La usan `std-code-review` y `std-milestone`, y figura en `AGENTS.md` y en el README.
  - **No** la instalan los instaladores del kit.
  - "Asistentes de IA" pasa a §9.
- Sección nueva **§8 Cadena de suministro** (regla transversal 13):
  - **pnpm en lugar de npm**, con `minimumReleaseAge`, `onlyBuiltDependencies`, `--frozen-lockfile` y cómo mudar (`pnpm import`);
  - Python con lockfile (`uv`, `exclude-newer`);
  - imágenes de Docker con versión exacta o digest;
  - **antigüedad mínima de N días** (por defecto 7) para paquetes, runtimes e imágenes;
  - **rutina de verificación** semanal, por fase y antes de desplegar. Cubre: inventario de `package.json`, dependencias del backend y Dockerfiles; antigüedad; auditorías; **búsqueda web de compromisos** de Node.js, Python, imágenes y cada dependencia directa; señales de alerta.
- Skill nueva **`std-dependency-audit`**, con el informe por paquete: versión, fecha, estado y acción.
- `stack.md` y los tres perfiles:
  - el gestor de paquetes (pnpm), el gestor del backend y la antigüedad mínima;
  - los comandos de auditoría y de fecha de publicación;
  - todos los `npx`/`npm run` pasan a `pnpm exec`/`pnpm run`, y `npx skills add` pasa a `pnpm dlx skills add`.
- **Dónde más se usa:**
  - `std-milestone`: la rutina al empezar una fase y la versión con antigüedad al agregar un paquete;
  - `std-code-review`: la fila "Dependencias";
  - `std-stack-setup`: pnpm por defecto y la antigüedad de 7 días;
  - las reglas de todas las herramientas y el checklist de `workflow.md`.
- Asistentes: no instalan ni actualizan dependencias sin seguir §8. Las búsquedas web llevan solo nombres y versiones públicas.

**Commits a nombre de la persona**
- Skill nueva **`std-commit-handoff`**:
  - el asistente no commitea ni deja rastro de agente en la historia (sin cambiar el usuario de git, sin `--author`, sin `Co-Authored-By` ni "Generated with");
  - al terminar cada hito deja el stage y entrega el mensaje recomendado `Hx.y: descripción`, con el código y el orden del hito;
  - qué hacer si la persona commitea algo distinto.
- `workflow.md §3`, `std-milestone`, `AGENTS.md`, el README (Tutorial 4) y las reglas de cada herramienta al día.

**Adopción en proyectos existentes**
- Skill nueva **`std-project-adoption`**:
  - auditoría de solo lectura de un proyecto establecido contra todo el kit (stack, línea base, seguridad, dependencias, base de datos, capas, frontend, tests, nombres y documentación);
  - el informe `docs/adoption_report.md`, con lo urgente arriba;
  - un plan por hitos, en orden: urgente → red de seguridad → proceso → base → capas → cosmético;
  - las rutinas que siguen después.
- Figura en `AGENTS.md` y en las reglas de cada herramienta.
- **Modo adopción en los instaladores** (`--adopt` / `-Adopt`), para proyectos ya creados:
  - nunca pisa nada: no se combina con `--force`, y el aviso de "ya existe" no sugiere forzar;
  - instala las normas y los procedimientos;
  - deja la plantilla `templates/adoption_report.md` en `docs/adoption_report.md`;
  - imprime los 5 pasos siguientes.
- Probado en sh y PowerShell: respeta un `AGENTS.md` existente y rechaza `--force`.
- README, Tutorial 2, reescrito con el modo adopción.

**Base de datos (`database.md`, reorganizada)**
- **§4 Normalización y relaciones (nueva):**
  - 1FN, 2FN y 3FN con ejemplos;
  - una tabla por tipo de relación;
  - **muchos a muchos siempre con tabla intermedia** (`unique` del par y columnas propias);
  - FK polimórficas solo validadas;
  - JSON solo para documentos;
  - desnormalizar solo con motivo medido.
- **§6 Estados con el patrón State (nueva):** catálogo con terminales, `<entidad>_status_transitions`, trigger que rechaza saltos no permitidos, lo calculado no es un estado, y cambios de varias tablas como función transaccional.
- **§9.1 Control de versión de la base (nueva):**
  - siempre una tabla que dice cuál fue la última migración corrida: la de la herramienta (`alembic_version`, `_prisma_migrations`, `django_migrations`, `flyway_schema_history`…) o `schema_migrations` propia;
  - el `.sql` incremental comprueba la versión anterior y registra la suya;
  - la consulta va en `stack.md §4` y en los perfiles.
- Reglas duras 1, 9 y 10, nombres (tabla intermedia, transiciones, tabla de control) y checklist al día. También `std-database-migration`, `std-code-review` y las reglas de base de cada herramienta.

**README del kit reescrito como tutoriales:**
1. instalar en un proyecto nuevo;
2. adoptar el estándar en uno existente;
3. declarar el stack;
4. trabajar por hitos;
5. rutinas (dependencias y auditoría de seguridad);
6. base de datos: versión, normalización y estados;
7. pasar de npm a pnpm.

Además: instalación manual por herramienta, seguridad del kit, y actualizar y personalizar.

**Arquitectura (`architecture.md`, regla transversal 12)**
- Integraciones enchufables **sin éxitos falsos**: `none` por defecto, adaptador de prueba solo fuera de producción, "no configurado" (503), alternativa manual (copiar), logs sin destinos ni contenidos, forma de ver los mensajes en desarrollo, integradores externos solo por la API.

**Base de datos (`database.md`, `std-database-migration`)**
- Una migración **no depende de valores que carga un seeder** (en una base nueva el esquema corre antes).
- Qué cubre la prueba en la base descartable (rechazos, históricos, permisos, seguridad de filas); operaciones de varias tablas como función transaccional.

**Diseño (`design-system.md`)**
- `*-foreground` solo sobre su color lleno; sobre fondos tenues, `text-foreground` o el color.
- §5.1 `Modal`: columna en la que solo se desplaza el cuerpo; nunca un modal encima de otro; sub-pasos en el mismo modal con "← Volver".

**Responsive (`responsive.md`, `std-responsive`)**
- Verificación con un navegador headless **manejado por su protocolo de depuración** (ancho real emulado, espera en tiempo real, medir `scrollWidth`); respuestas del API simuladas para revisar estados con datos. La captura con reloj virtual no espera la red.

**Tests (`testing.md`, `std-backend-tests`)**
- Adaptadores de prueba activados solo dentro del test; credenciales de un solo uso con todos sus casos; mirar la base (solo lectura) ante un 500 del entorno real.

**Sin dependencia de una herramienta**
- Las skills se instalan **siempre** en `docs/standards/skills/` como procedimientos neutrales; `.claude/skills/` queda solo si se elige esa herramienta.
- `AGENTS.md` lista los procedimientos por tarea; las reglas de Cursor, Copilot, Windsurf, Cline y Gemini apuntan a esa carpeta.
- `security.md` ya no nombra los ajustes locales de una herramienta en particular.
- Reglas por herramienta y skills (`std-code-review`, `std-frontend-component`, `std-backend-module`, `std-flow-design`) al día con todo lo anterior.

## 1.1.0 — 2026-10-15

- **Stack configurable:** las normas pasan a ser independientes de la tecnología. Cada proyecto declara frontend, backend, base, carpetas, equivalencias de patrones y comandos en `standards/stack.md` (plantilla).
- `profiles/`: tres stacks listos (Next.js + FastAPI + PostgreSQL, React/Vite + NestJS + PostgreSQL, Nuxt + Django + PostgreSQL).
- Skill nueva `std-stack-setup`: detecta lo que hay en el repo, pregunta lo que falta y completa `stack.md`.
- Instaladores: `--stack <perfil>` / `-Stack` y `--list-stacks` / `-ListStacks`, con validación del nombre.
- Normas, skills y reglas por herramienta leen comandos y rutas de `stack.md`; `globs` y `applyTo` con extensiones de varios lenguajes.

## 1.0.0 — 2026-10-15

- Primera versión: normas (`standards/`), 7 skills (`skills/`), reglas para Claude Code, AGENTS.md, Cursor, GitHub Copilot, Windsurf, Cline y Gemini CLI (`rules/`), e instaladores seguros para sh y PowerShell (`scripts/`).
