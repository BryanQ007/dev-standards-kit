# CLAUDE.md

Este archivo solo conecta Claude Code con las normas del proyecto. **La fuente de verdad es [docs/standards/](docs/standards/README.md)**; no se copian reglas acá.

- Idioma: respuestas, documentación y commits en el idioma del equipo; identificadores de código en inglés.
- Commits: a nombre de la persona. No commitear ni dejar rastro de agente (sin coautores, sin "Generated with", sin cambiar el usuario de git). Al terminar cada hito, dejarlo en stage y entregar el mensaje `Hx.y: descripción` con el código y el orden del hito (skill `std-commit-handoff`).
- Un hito por vez en el árbol de trabajo. La documentación de `docs/` va en el mismo commit y no cuenta para el límite de archivos (`docs/standards/workflow.md`).

## Normas y stack (se cargan automáticamente)

@docs/standards/README.md

@docs/standards/stack.md

@docs/standards/project-rules.md

Si `stack.md` tiene marcadores `<…>`, completarlo primero con la skill `std-stack-setup`.

El nivel de exigencia está en `stack.md §1` (sin declarar, `producción`). [docs/standards/levels.md](docs/standards/levels.md) dice qué se ajusta en `prototipo` e `interno`. Nunca bajarlo por cuenta propia.

Según el área que se toque, leer además (o usar la skill correspondiente):
- Frontend: [docs/standards/frontend.md](docs/standards/frontend.md) · skill `std-frontend-component`
- Responsive: [docs/standards/responsive.md](docs/standards/responsive.md) · skill `std-responsive`
- Sistema de diseño: [docs/standards/design-system.md](docs/standards/design-system.md)
- Backend: [docs/standards/backend.md](docs/standards/backend.md) · skill `std-backend-module`
- Base de datos: [docs/standards/database.md](docs/standards/database.md) · skill `std-database-migration`
- Tests: [docs/standards/testing.md](docs/standards/testing.md) · skill `std-backend-tests`
- Flujos: [docs/standards/flows.md](docs/standards/flows.md) · skill `std-flow-design`
- Hitos y commits: [docs/standards/workflow.md](docs/standards/workflow.md) · skill `std-milestone`
- Decisiones técnicas: `docs/decisions/` · skill `std-decision-record` ([docs/standards/workflow.md §1.1](docs/standards/workflow.md)). Las propone el asistente; las acepta la persona.
- Operación y despliegue: [docs/standards/operations.md](docs/standards/operations.md) · skill `std-release`. No desplegar, restaurar ni correr migraciones en un entorno compartido por cuenta propia.
- Contenedores: [docs/standards/containers.md](docs/standards/containers.md). Preguntar el armado (separado o monolítico) antes del primer `Dockerfile`.
- Diseño del código (funciones, reglas puras, límites entre módulos): [docs/standards/code-design.md](docs/standards/code-design.md).
- Rendimiento: [docs/standards/performance.md](docs/standards/performance.md) · Accesibilidad: [docs/standards/accessibility.md](docs/standards/accessibility.md).
- Errores: skill `std-bugfix` (reproducir, test que falla, corregir). API y fechas: [docs/standards/architecture.md §4](docs/standards/architecture.md).
- Revisión: skill `std-code-review`
- Actualizar el kit de normas: skill `std-kit-update`. Si una norma no está en `docs/standards/`, esa área no se instaló porque el proyecto no la tiene.

## Estado actual

@docs/current_stage.md
