# Normas de desarrollo — índice

Punto de entrada **único y neutral**. Son archivos Markdown planos: los lee cualquier persona o herramienta (Claude Code, Cursor, Copilot, Codex, Windsurf, Cline, Gemini…). Los archivos propios de cada herramienta (`CLAUDE.md`, `AGENTS.md`, `.cursor/rules/`, `.github/copilot-instructions.md`…) **no copian** estas normas: solo apuntan acá.

> **Procedimientos paso a paso:** en [skills/](skills/) (`<procedimiento>/SKILL.md`): empezar o cerrar un hito, crear un componente, un módulo o una migración, documentar un flujo, revisar cambios. Son Markdown plano y no dependen de ninguna herramienta: un asistente los sigue cuando la tarea coincide, y una persona también.

> Se instalan en el proyecto como `docs/standards/`. Las normas son **independientes de la tecnología**: cada proyecto declara su stack (frontend, backend, base, carpetas, comandos) en [stack.md](stack.md), y las normas y skills lo leen de ahí. Las rutas de ejemplo usan `<frontend>/` y `<backend>/`.

> **Lo propio de cada proyecto:** las reglas del equipo van en [project-rules.md](project-rules.md), que el kit nunca toca; las normas no se editan, así una actualización no choca con nada. Se instalan solo las normas de las **áreas** que tiene el proyecto (frontend, backend, base de datos, contenedores; se ven en `.kit-manifest`). Si un enlace de esta tabla no abre, esa área no aplica al proyecto.

## Normas por área

| Área | Archivo | Leer cuando… |
|---|---|---|
| **Stack del proyecto** | [stack.md](stack.md) | **siempre primero**: tecnologías de front y back, carpetas, comandos y equivalencias de cada patrón |
| **Nivel de exigencia** | [levels.md](levels.md) | se arma el proyecto, se planifica un hito o se quiere saber qué se puede posponer |
| Arquitectura | [architecture.md](architecture.md) | se arma un proyecto nuevo o se agrega un módulo o una integración |
| Frontend | [frontend.md](frontend.md) | se crean o modifican componentes, páginas, hooks, tipos o services del frontend |
| Responsive | [responsive.md](responsive.md) | se toca cualquier pantalla, layout o componente visual |
| Accesibilidad | [accessibility.md](accessibility.md) | se toca cualquier pantalla, formulario o componente |
| Sistema de diseño | [design-system.md](design-system.md) | se tocan colores, tipografía, dark mode, charts o el UI kit |
| Backend | [backend.md](backend.md) | se crean o modifican módulos, endpoints, services, repositories, DAOs o integraciones |
| Base de datos | [database.md](database.md) | se diseñan tablas, catálogos, históricos, RLS, migraciones o seeders |
| Tests | [testing.md](testing.md) | se crean o modifican tests, o se cierra un hito |
| Flujos | [flows.md](flows.md) | se documenta o cambia un comportamiento en `docs/flows/` (estados, pantallas, pasos función → HTTP → base, diagramas) |
| Nombres | [naming.md](naming.md) | siempre: aplica a todo el código |
| Diseño del código | [code-design.md](code-design.md) | siempre: tamaño de las funciones, reglas puras, límites entre módulos |
| Rendimiento | [performance.md](performance.md) | se crea un listado, una consulta, una búsqueda, una exportación o una pantalla pesada |
| Seguridad | [security.md](security.md) | siempre: secretos, datos personales, permisos y acciones críticas |
| Contenedores | [containers.md](containers.md) | se crea o cambia un `Dockerfile`, un `compose` o la imagen base |
| Operación | [operations.md](operations.md) | se agregan logs, jobs o controles de estado, se despliega, o algo falla en un entorno |
| Proceso de trabajo | [workflow.md](workflow.md) | se planifica, se cierra un hito o se hace un commit |

## Reglas transversales (aplican siempre)

Valen para todos los niveles. El **nivel** del proyecto (`stack.md §1`; sin declarar, `producción`) ajusta solo lo que dice la tabla de [levels.md §2](levels.md): tests, documentos previos, rutinas y tamaño de los hitos.

1. **Ningún archivo de código supera 200 líneas.** Al acercarse a 150, se modulariza.
2. **Una responsabilidad por archivo, clase o componente.**
3. **Las reglas de negocio viven en los services del backend**, nunca en la UI. Se documentan y se citan por código (`RN-xx`).
4. **Los colores y tokens visuales viven en un solo archivo de tema.**
5. **Multi-tenant:** todo acceso a datos se resuelve por la organización (o el tenant) de la sesión.
6. **Bajas lógicas:** nada de negocio se borra físicamente; se da de baja con motivo y queda en el historial.
7. **Sin datos inventados ni personales** en código, tests o seeders. Nunca credenciales en el repositorio.
8. **Nombres compuestos y descriptivos**: verbo + objeto en funciones, sustantivo compuesto en variables, `is_/has_` en booleanos ([naming.md](naming.md)).
9. **Responsive, mobile first:** de 360 px a escritorio, sin scroll horizontal de la página ([responsive.md](responsive.md)).
10. **Primero la especificación, después el código** ([workflow.md](workflow.md)).
11. **Idioma:** documentación, mensajes de commit y respuestas en el idioma del equipo; identificadores de código en inglés.
12. **Integraciones enchufables, sin éxitos falsos:**
    - toda capacidad externa (mensajería, firma, pagos, IA) va detrás de un puerto, con un adaptador de prueba solo para desarrollo;
    - sin proveedor real, responde **"no configurado"**;
    - nunca simula un envío, una firma ni un cobro ([architecture.md §7](architecture.md)).
13. **Cadena de suministro segura** ([security.md §8](security.md)):
    - **pnpm** en lugar de npm;
    - lockfile versionado;
    - **ninguna versión de paquete, runtime o imagen con menos de N días publicada** (`stack.md`, por defecto 7);
    - rutina de verificación con auditoría y búsqueda de compromisos (`std-dependency-audit`).

14. **Operable desde el primer uso real** ([operations.md](operations.md)): logs con `request_id` y sin datos personales, backup **restaurado** al menos una vez y vuelta atrás conocida antes de desplegar. El asistente prepara el despliegue; la persona lo ejecuta.

15. **API que no pisa ni duplica** ([architecture.md §4](architecture.md)): límite de peticiones en lo que se puede abusar, `row_version` contra la edición simultánea, `Idempotency-Key` en lo que cobra, envía o confirma. Momentos en UTC (`timestamptz`) y días como `date`; "hoy" según la zona de la organización.

16. **Contenedores con armado acordado** ([containers.md](containers.md)): el armado (separado o monolítico) lo elige la persona y queda en `stack.md`; imágenes oficiales o verificadas con versión exacta; sin root ni secretos en la imagen; la misma imagen en todos los entornos.

17. **Funciones chicas, reglas puras y módulos con límites** ([code-design.md](code-design.md)): hasta 40 líneas, 4 parámetros y complejidad 10 por función; cada `RN-xx` que se decide con datos es una función pura; un módulo no importa el interior de otro. Lo controla el linter.

18. **Rendimiento sin sorpresas** ([performance.md](performance.md)): todo listado paginado en el servidor, sin consultas dentro de bucles, índices en las FKs y los filtros, timeouts en lo externo. Lo demás se optimiza con mediciones.

19. **Accesible para cualquier persona** ([accessibility.md](accessibility.md)): WCAG 2.2 AA; todo se puede hacer con teclado, con labels y foco visible. Los flujos críticos se prueban en el navegador ([testing.md §5](testing.md)).

20. **Las decisiones técnicas quedan escritas** ([workflow.md §1.1](workflow.md)): elegir o cambiar una tecnología, el armado, una pieza de infraestructura o un contrato deja una decisión en `docs/decisions/`, con las opciones que se compararon. La propone el asistente y la acepta la persona; una aceptada no se edita, se reemplaza.

## Reglas de trabajo por hito (resumen)

- **Un hito = un commit = máx. 8 archivos:** hasta **5 de trabajo** + **3 de seguimiento** (plan, changelog, estado actual). En un `prototipo`, hasta 10 de trabajo.
- **La documentación no cuenta para el límite y va siempre en el mismo commit:** reglas, modelo de datos, arquitectura, flujos, specs y normas. Los 5 de trabajo son código, tests, migraciones, SQL y configuración.
- Si un hito necesita más de 5 archivos de trabajo, se parte **antes** de empezar.
- Un solo hito por vez en el árbol de trabajo, con un identificador que no exista en el plan.
- Cada entrada del changelog termina con **"Comandos ejecutados"**, sin secretos (`<oculto>`), y lleva **"Cómo se usa"** cuando cambia algo para quien usa el sistema.

Detalle: [workflow.md](workflow.md).

## Antes de empezar cualquier tarea

0. Si `stack.md` tiene marcadores `<…>` sin completar, completarlo primero (skill `std-stack-setup`).
1. Leer el estado actual y el hito en el plan.
2. Revisar el flujo y las reglas de negocio afectadas.
3. Leer la norma del área que se va a tocar.
