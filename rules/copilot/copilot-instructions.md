# Instrucciones para GitHub Copilot

La fuente de verdad son las normas de `docs/standards/` (empezar por `docs/standards/README.md`). **Las tecnologías de frontend y backend, las carpetas y los comandos están en `docs/standards/stack.md`**: usarlas y no agregar otras sin acordarlo. Leer también `docs/standards/project-rules.md` (reglas propias del proyecto, que suman a las normas). Este archivo solo resume y apunta.

- Ningún archivo de código supera 200 líneas; una responsabilidad por archivo.
- Backend: `router → service → repository → DAO`; reglas de negocio solo en services; todo filtrado por organización; errores de dominio con `code`; sin borrado de negocio (bajas lógicas con motivo); acciones críticas con permiso, confirmación y motivo cuando el catálogo lo exige.
- Frontend: vista sin lógica + lógica aparte (equivalencia en `stack.md §3`); `lógica → service → cliente HTTP`; colores solo del tema; mobile first (360 px a escritorio).
- Base de datos: normalizada (3FN, muchos a muchos con tabla intermedia), catálogos en tablas (sin enums), estados con patrón State, histórico por trigger, aislamiento por organización, migración aplicada inmutable y versión en tabla de control.
- Nombres compuestos y descriptivos en inglés (`fetchProjectsList`, `is_organization_scoped`); nada de `data`, `res`, `get`, `run`.
- Nunca secretos, valores del `.env` ni datos personales en código, tests o seeders.
- Tests: unitario con fakes de la misma firma + integración; solo datos sintéticos.
- Integraciones detrás de un puerto: sin proveedor, "no configurado"; nunca un éxito simulado (`docs/standards/architecture.md §7`).
- Un hito = máx. 5 archivos de trabajo + 3 de seguimiento. La documentación de `docs/` va en el mismo commit y no cuenta (`docs/standards/workflow.md`).
- **Nivel de exigencia** (`stack.md §1`; sin declarar, `producción`): `docs/standards/levels.md` dice qué se ajusta. Lo pospuesto se anota en `docs/plan.md`. Nunca bajar el nivel por cuenta propia.
- Procedimientos paso a paso (hito, componente, módulo, migración, flujo, revisión): `docs/standards/skills/<procedimiento>/SKILL.md`, para cualquier herramienta.
- Dependencias: **pnpm** (nunca npm/npx), lockfile versionado, ninguna versión con menos de N días publicada; rutina `std-dependency-audit` con auditoría y búsqueda de compromisos (`security.md §8`).
- **Errores:** reproducir, escribir un test que falle y recién ahí corregir (`std-bugfix`). **API y fechas** (`architecture.md §4`): límite de peticiones, `row_version`, `Idempotency-Key`; momentos en UTC y días como `date`.
- **Operación** (`docs/standards/operations.md`): logs en JSON con `request_id` y sin datos personales; migraciones compatibles con la versión anterior; backup restaurado y vuelta atrás conocida antes de desplegar (`std-release`). El asistente nunca despliega, restaura ni corre migraciones en un entorno compartido por su cuenta.
- **Contenedores** (`docs/standards/containers.md`): preguntar a la persona el armado (separado o monolítico) antes del primer `Dockerfile` y anotarlo en `stack.md §1.1`; imágenes oficiales o verificadas, con versión exacta y digest; etapas, usuario sin privilegios y ningún secreto en la imagen; un `compose` por entorno sobre la misma imagen.
- **Diseño, rendimiento y accesibilidad:** funciones de hasta 40 líneas, 4 parámetros y complejidad 10; cada `RN-xx` que se decide con datos es una función pura; ningún import al interior de otro módulo (`code-design.md`). Listados paginados y sin consultas dentro de bucles (`performance.md`). Elementos nativos, teclado, labels y foco visible (`accessibility.md`); los flujos críticos, probados en el navegador (`testing.md §5`).
- **Decisiones técnicas** (`docs/standards/workflow.md §1.1`): elegir o cambiar una tecnología, el armado de contenedores, una pieza de infraestructura o un contrato deja una decisión en `docs/decisions/` (procedimiento `std-decision-record`). El asistente la propone; la acepta la persona. Una aceptada no se edita: se reemplaza.
- Proyecto ya existente: auditarlo y adaptarlo por hitos con el procedimiento `std-project-adoption`.
- Commits a nombre de la persona: el asistente no commitea ni deja rastro de agente (ni coautor, ni "Generated with", ni cambia el usuario de git); al terminar cada hito deja stage y entrega el mensaje `Hx.y: descripción` con el código y orden del hito (`std-commit-handoff`).
