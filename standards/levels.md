# Niveles de exigencia

No todo proyecto necesita lo mismo: un prototipo que se descarta en dos semanas no justifica el proceso de un sistema en producción. Cada proyecto declara su nivel en [stack.md §1](stack.md), y este archivo dice **qué se ajusta y qué no se ajusta nunca**.

**Sin nivel declarado, vale `producción`.**

## 1. Qué nivel corresponde

| Nivel | Cuándo | Datos | Quién accede |
|---|---|---|---|
| `prototipo` | Validar una idea. Se puede tirar | Solo sintéticos | El equipo, en local o en un entorno cerrado |
| `interno` | Lo usa de verdad un grupo conocido | Reales, no sensibles | Personas con cuenta; nada público |
| `producción` | Cualquier otro caso | Reales | Cualquiera |

**El nivel sube solo, sin importar lo declarado:**
- entra un dato real → deja de ser `prototipo`;
- hay datos sensibles (salud, finanzas, sueldos, menores), una página o un enlace público, o cobros → es `producción`.

Ante la duda entre dos niveles, vale el más exigente.

## 2. Qué se ajusta

Solo lo de esta tabla. En estos temas, la tabla gana sobre la norma del área; en todo lo demás, la norma vale completa.

| Tema | `prototipo` | `interno` | `producción` |
|---|---|---|---|
| Documentos antes del código ([workflow.md §1](workflow.md)) | `context.md` y las reglas `RN-xx` que se implementan | + el flujo de lo que se toca | Todos |
| Archivos de trabajo por hito ([workflow.md §2](workflow.md)) | Hasta 10 | Hasta 5 | Hasta 5 |
| Changelog | Una línea por hito | Completo | Completo |
| Decisiones técnicas ([workflow.md §1.1](workflow.md)) | Las que cambian `stack.md` o el armado, con contexto y decisión | Todas las de §1.1 | Todas las de §1.1 |
| Tests ([testing.md](testing.md)) | Unitario de cada `RN-xx` | + integración de las acciones críticas y del aislamiento entre organizaciones, y el flujo principal en el navegador | Todo `testing.md` |
| Histórico de estados por trigger ([database.md](database.md)) | Se puede posponer | Completo | Completo |
| Revisión de pantallas ([responsive.md](responsive.md)) | 390 y 1280 px | 390, 768 y 1280 px | 390, 768 y 1280 px |
| Rutina de dependencias ([security.md §8.4](security.md)) | Al agregar o actualizar un paquete | + una vez por mes y antes de desplegar | + una vez por semana y al empezar cada fase |
| Auditoría de seguridad ([security.md §7](security.md)) | No hace falta | Antes de habilitar el acceso | Según la norma |
| Contenedores ([containers.md](containers.md)) | §1 y §2: armado acordado e imágenes confiables; ningún secreto en la imagen | + §3 a §6 | Todo `containers.md` |
| Rendimiento ([performance.md](performance.md)) | §1: paginación, sin consultas en bucles, índices y timeouts | + §2 a §4 | + presupuestos medidos (§5) antes del primer uso real |
| Accesibilidad ([accessibility.md](accessibility.md)) | Elementos nativos, teclado y labels | Todo §1, con linter y analizador | + revisión con lector de pantalla (§3) |
| Operación ([operations.md](operations.md)) | §1 a §3: estado, logs y `request_id` | + backups restaurados, vuelta atrás y runbook (§5 a §9) | Todo `operations.md` |

## 3. Qué no se ajusta nunca

Corregirlo después cuesta más que hacerlo bien desde el principio, o el daño no se puede deshacer:
- sin secretos en el repositorio ni datos personales en código, tests o seeders;
- todo acceso a datos filtrado por organización;
- permisos y confirmación en las acciones críticas;
- reglas de negocio en los services, y las capas sin saltos;
- bajas lógicas, base normalizada y migraciones aplicadas inmutables, con su versión registrada;
- integraciones sin éxitos simulados;
- pnpm, lockfile y antigüedad mínima de las versiones;
- 200 líneas por archivo, funciones dentro de los límites de `code-design.md`, ningún import al interior de otro módulo y nombres descriptivos;
- commits a nombre de la persona.

## 4. Lo que se pospone queda anotado

Cada cosa que el nivel permite posponer y se pospone va a `docs/plan.md`, en una sección **"Para subir de nivel"**. Sin esa lista, un prototipo llega a producción sin que nadie sepa qué le falta.

## 5. Subir de nivel

1. Correr `std-project-adoption` contra el nivel **nuevo**.
2. Sumar lo que falta al plan, como una fase propia, junto con lo anotado en "Para subir de nivel".
3. Completar esa fase.
4. Recién ahí cambiar el nivel en `stack.md` y habilitar los datos reales o el acceso nuevo.

Bajar de nivel lo decide la persona responsable, y el motivo queda en el changelog. Un asistente nunca baja el nivel ni lo da por bajado para terminar antes.
