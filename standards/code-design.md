# Normas de diseño del código

> **Aplica a:** todo el código, frontend y backend. Las capas y su responsabilidad están en [backend.md §3](backend.md) y [frontend.md](frontend.md); los nombres, en [naming.md](naming.md). Cómo se controla con el linter de cada stack: §6 y [stack.md §4](stack.md).

La meta: **cada pieza se entiende sola, se prueba sin armar medio sistema y se cambia sin romper otra.**

## 1. Funciones

| Límite | Valor | Si se supera |
|---|---|---|
| Líneas por función | 40 | Extraer pasos con nombre propio |
| Parámetros | 4 | Un DTO o un objeto de opciones con nombre |
| Niveles de anidación | 3 | Salir temprano (*guard clauses*) o extraer |
| Complejidad ciclomática | 10 | Partir por casos, o una tabla de decisión en lugar de `if` encadenados |

- **Salir temprano:** lo que no sirve se valida y se corta al principio; el camino feliz queda sin sangría.

  ```python
  def calculate_invoice_total(invoice_lines: list[InvoiceLine]) -> Decimal:
      if not invoice_lines:
          return Decimal("0")
      return sum((line.unit_price * line.quantity for line in invoice_lines), Decimal("0"))
  ```
- **Una cosa por función, a un solo nivel:** o coordina pasos, o hace un paso. No las dos.
- **Sin parámetros booleanos que cambian el comportamiento** (`save_project(project, True)`): dos funciones con nombre propio.
- **Sin efectos escondidos:** una función `calculate_*`, `is_*`, `has_*` o `build_*` no guarda, no envía, no escribe en el log y no cambia sus argumentos.
- **Lo que se recibe no se modifica:** se devuelve un valor nuevo. Los DTOs y los valores de dominio son inmutables cuando el lenguaje lo permite.
- **Sin estado global que cambia:** nada de variables de módulo que se escriben en tiempo de ejecución. La configuración se lee una vez y es de solo lectura.

## 2. Reglas puras y coordinadores

El código se separa en dos clases de piezas:

| | Reglas puras | Coordinadores |
|---|---|---|
| Qué hacen | Calculan, validan o deciden | Buscan los datos, llaman a las reglas, guardan y avisan |
| De qué dependen | Solo de sus argumentos | Repositories, puertos, cliente HTTP, reloj: todo inyectado |
| Ejemplos | `ensure_project_can_be_deactivated`, `calculate_invoice_total`, `build_active_filter_labels` | Service o handler del backend; hook, composable o servicio del componente en el frontend |
| Dónde (backend) | `modules/<mod>/rules` | `service` / `handlers` ([backend.md §3.1](backend.md)) |
| Dónde (frontend) | `<Componente>.utils` o `features/<mod>/utils/` | La lógica del componente (`useX`) |
| Cómo se prueban | Test unitario directo, sin fakes | Con fakes ([testing.md §3](testing.md)) |

- **Toda regla `RN-xx` que se puede decidir con datos va como función pura.** Recibe lo que necesita ya leído y devuelve un resultado o lanza el error de dominio. El service solo junta los datos y la llama:

  ```python
  # modules/projects/rules.py
  def ensure_project_can_be_deactivated(open_task_count: int) -> None:
      """RN-12: un proyecto con tareas abiertas no se da de baja."""
      if open_task_count > 0:
          raise ConflictError("Tiene tareas abiertas", code="has_open_tasks")
  ```
- **El reloj y lo aleatorio entran como argumento** (`current_time`, `generated_id`), nunca se leen adentro de una regla ([architecture.md §4.4](architecture.md)).
- **En el frontend** no hay reglas de negocio ([frontend.md §1](frontend.md)), pero sí cálculos de presentación: totales a mostrar, filas armadas desde un DTO, etiquetas de filtros. Van como funciones puras en `.utils`; el hook queda con el estado, los efectos y las llamadas.

## 3. Límites entre módulos

- **Cada módulo tiene una entrada pública:** su service o sus handlers en el backend, y el `index` del feature en el frontend. El resto es interno.
- **Un módulo nunca importa el repository, el DAO, los DTOs internos ni los componentes internos de otro.**
  - Si necesita datos de otro módulo, llama a su entrada pública.
  - Si tiene que reaccionar a un cambio de otro módulo, usa un evento (outbox, [backend.md §7](backend.md)).
- **Sin importaciones circulares**, ni entre módulos ni entre archivos del mismo módulo.
- **Las dependencias van en un solo sentido:** `módulos → shared / core`. `shared/`, `core/` e `integrations/` nunca importan un módulo de negocio.
- **Compartido es genérico:** `shared/`, `src/hooks/` y `components/ui/` no tienen nombres de negocio.
  - Lo repetido se mueve al segundo uso ([frontend.md §3](frontend.md)).
  - Una abstracción nueva (clase base, interfaz genérica, parámetro de configuración) espera al **tercer** caso real: la que se arma por adelantado casi siempre se equivoca.
- Se controla con una herramienta en CI (§6), no solo en la revisión.

## 4. Comentarios

- **El código dice qué; el comentario dice por qué:** la regla que aplica (`RN-xx`), el límite de un proveedor, la razón de un caso raro.
- Los métodos públicos de services y handlers citan su `RN-xx` en la documentación del método.
- **Nada de código comentado:** para eso está git.
- **Un `TODO` lleva el hito que lo resuelve** (`TODO(H4.2): …`). Sin hito, se anota en el plan o se borra.

## 5. Errores

- **Se valida en el borde:** el DTO rechaza la forma; adentro se confía en los tipos y no se vuelve a validar lo mismo.
- **Un error no se devuelve como `None`, `false` ni `-1`:** se lanza el error de dominio o se usa un tipo de resultado explícito.
- **Ninguna excepción se traga:** se maneja, se traduce o se deja subir. Un `catch` vacío o que solo escribe en el log y sigue es un error escondido.

## 6. Control automático

Los límites de §1 y §3 los controla el linter, en el editor, en el pre-commit y en CI:

| Regla | Python (ruff) | TypeScript / JavaScript (ESLint) |
|---|---|---|
| Complejidad | `C901` con `max-complexity = 10` | `complexity: ["error", 10]` |
| Parámetros | `PLR0913` con `max-args = 4` | `max-params: ["error", 4]` |
| Ramas | `PLR0912` con `max-branches = 10` | (lo cubre `complexity`) |
| Tamaño de una función | `PLR0915` con `max-statements = 30` (cuenta sentencias, no líneas) | `max-lines-per-function: ["error", { "max": 40, "skipBlankLines": true, "skipComments": true }]` |
| Anidación | (lo cubre `C901`; se mira en la revisión) | `max-depth: ["error", 3]` |
| Ciclos de importación | `import-linter` | `import/no-cycle` o la herramienta de límites |
| Límites entre módulos | `import-linter` (contratos `forbidden`, `independence`, `layers`) | `dependency-cruiser` o `eslint-plugin-boundaries` |

- En otro lenguaje se usa el linter equivalente, y se anota en `stack.md`.
- Las herramientas nuevas son dependencias como cualquier otra: con lockfile y antigüedad mínima ([security.md §8](security.md)).
- **Una excepción** se marca en la línea (`# noqa: C901`, `// eslint-disable-next-line complexity`) con el motivo en el mismo comentario. La revisión de código las mira una por una.
- **En un proyecto que ya existe:** se activan como advertencia, se listan los casos y se corrigen por hitos. El código nuevo o tocado cumple desde el primer día.

## 7. Checklist

- [ ] Funciones dentro de los límites de §1, o con la excepción y su motivo.
- [ ] Cada `RN-xx` nueva es una función pura con su test unitario directo.
- [ ] El reloj y lo aleatorio entran como argumento.
- [ ] Ningún import al interior de otro módulo, ni ciclos; el control de límites pasa.
- [ ] Sin código comentado, sin `TODO` sin hito y sin excepciones tragadas.
