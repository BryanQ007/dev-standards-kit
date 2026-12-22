---
name: std-kit-update
description: Actualiza el proyecto a una versión nueva de dev-standards-kit sin perder lo propio - simula, aplica cuando la persona confirma, combina los .new, suma a stack.md lo que pide cada versión y entrega el commit. Usar cuando el usuario diga "actualizá el kit", "traé la versión nueva de las normas", "hay una versión nueva del estándar" o cuando aparezcan archivos .new en docs/standards/.
---

# Actualizar el kit en el proyecto

En el proyecto no está el kit: están sus normas en `docs/standards/`, las skills en `docs/standards/skills/` y los puentes de cada herramienta. La versión instalada, lo elegido (herramientas, skills, áreas, perfil) y la huella de cada archivo están en `docs/standards/.kit-manifest`. **La actualización la hace el instalador de una copia nueva del kit, apuntando a este proyecto.**

**El asistente simula, explica y combina. Aplica la actualización solo cuando la persona lo confirma, y no commitea.**

## Antes

1. **Versión instalada:** leer `version=` y `areas=` del manifiesto.
2. **Árbol limpio:** `git status`. Si hay cambios sin commitear, pedir que se commiteen antes, para ver con claridad qué cambia el kit.
3. **Copia nueva del kit:** preguntar dónde está. Si no hay, la persona la baja fuera del proyecto (README del kit, "Dónde poner el kit"). Nunca bajarla ni ejecutarla sin que la persona lo pida.
4. **Leer el `CHANGELOG.md` del kit** desde la versión instalada hasta la nueva, y resumir en pocas líneas qué cambia para este proyecto.

## Actualizar

5. **Simular:** `sh <kit>/scripts/install.sh --target . --update` (PowerShell: `<kit>\scripts\install.ps1 -Target . -Update`). Mostrar el resumen: qué se actualiza, qué queda en `.new`, qué documentos se crean.
6. **Aplicar** con `--apply` / `-Apply`, solo si la persona confirma.

## Después

7. **Cada `.new`:** comparar con el archivo del proyecto. Si el proyecto había editado una norma, pasar esa regla a `docs/standards/project-rules.md` (o mantenerla si es una decisión registrada), dejar la norma con el texto nuevo del kit y borrar el `.new`. Si no se entiende por qué estaba el cambio, preguntar antes de descartarlo.
8. **`stack.md`:** el instalador nunca lo toca. Sumar a mano las filas que pide cada versión en "Lo que pide cada versión nueva" (la salida del instalador, sacada del CHANGELOG), con los valores de este proyecto; si un valor no se conoce, preguntarlo o dejar `<…>`.
9. **Documentos nuevos** (p. ej. `docs/decisions/`, `project-rules.md`): se crean vacíos. No completarlos con supuestos.
10. **Verificar:** que no quede ningún `.new`, que `stack.md` no tenga marcadores sin explicar y que los enlaces de `CLAUDE.md` o `AGENTS.md` lleven a archivos que existen.
11. **Entregar** el resumen y el mensaje de commit recomendado, a nombre de la persona (`std-commit-handoff`): `Kit de normas: actualización a X.Y.Z`, con lo que se combinó a mano en el cuerpo. El manifiesto va en el mismo commit.

## Lo que no se hace

- Copiar a mano archivos del kit al proyecto, en lugar de usar el instalador: se pierde la huella del manifiesto.
- `--force` para "terminar rápido": reemplaza lo que el proyecto modificó.
- Borrar un archivo que el kit ya no trae sin preguntar: puede estar en uso.
